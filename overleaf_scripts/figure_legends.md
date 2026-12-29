# Figure legends for the deliverable

**One legend per figure in `spillover/results/overleaf/`**, written to be
pasted into `\caption{}` in Overleaf. Created 2026-12-29 (Anne Scharf: *"create
a md with the planned figure legends for all figures contained in the
results/overleaf folder"*).

It lives here, beside the scripts that draw the figures, and **not** in
`spillover/results/overleaf/` itself, because `results/` is not in git: a file
there would be invisible to the other session and would be lost with the next
clean-up.

## The rules of this file

1. **A figure and its legend change together.** Whoever changes what a figure
   shows — the script, the species set, the variant, the day drawn — updates
   the legend in the same edit. A legend that describes an older figure is
   worse than no legend.
2. **Anne Scharf edits this file too.** Her wording stands. An assistant may
   add a legend for a new figure, and must **ask before rewriting an existing
   legend** that it did not write itself — including when the figure has
   changed: say what moved and propose the new sentence, do not overwrite it.
3. **Same figure, several sites: one legend.** `fig_urban_{site}.png` and
   `fig_carriers_{site}.pdf` are the same figure three times, so they have one
   legend each, with `{Site}` where the name goes.
4. Numbers that belong to one run — which species, which pixel, which day the
   virus reaches town — stay in the **text**, not in the legend, so the legend
   survives a rerun. What the legend must carry is **what the colour and the
   axes are**.

---

## `fig_sites.pdf`

Drawn by `fig_spillover_buildup.R` (a plain run). The three start pixels.

> **The three start pixels.** The wetlands the spillover model is run from:
> Doñana (ES), Valle Averto (IT) and Haringvliet (NL). Each point is the 1 km
> cell that `05_start_pixels.R` chose for that site — the cell with the most
> species that have all four data sets (a fitted movement kernel, WNV infection
> parameters, habitat suitability and a weekly eBird abundance index), among
> the cells of the sample polygon whose PROBA-V water share (seasonal +
> permanent) is at least 10 % — "one pixel of a wetland". The same count picks
> the week, since suitability and abundance are values at a place *and* in a
> week. The label gives the number of such species at the pixel. The virus is assumed to be detected in that one
> cell, and every surface in the following figures starts there.

---

## `fig_showcase_set{A|B}_kernel.png`

Drawn by `fig_spillover_show_case.R`. Six species × five days, the movement
kernel alone.

> **What the movement kernel alone says, for six species.** Each row is one
> species of the Doñana show case, labelled with the movement type it stands
> for: medium step, long step and heavy tail, and within each pair the species
> with the faithful roost above the one with the loose roost. Each column is a
> day after the detection. The colour is the probability
> that **the bird** is in that 1 km cell on that day, given that it was in the
> start pixel (red cross) on day 0 — the fitted daily-movement kernel and
> nothing else: no habitat, no land mask, so probability spreads over sea and
> outside the species' range exactly as the kernel says. This is the baseline
> the next two figures are read against, not a result on its own. The colour
> scale is logarithmic and is the same in all three figures. **Every row has
> its own window** — the box holding 99 % of that species' surface on the last
> day, which differs by a factor of twenty between them — so panels may only be
> compared across a row, and each carries its own scale bar. Under each species
> the row label gives **how far its surface reaches**: the great-circle radius
> from the start cell holding 99 %, 90 % and 50 % of the day's probability
> mass, on the first and on the last day drawn, with the growth between the
> two in brackets. The three shares answer different questions and need not
> agree — 99 % is how far the rare long jump goes, 50 % where the bulk of the
> probability sits — and a species whose 50 % radius grows much faster than
> its 99 % one is filling in behind a front that was already there.

---

## `fig_showcase_set{A|B}_kernel_hsm.png`

Same grid, with habitat suitability.

> **What habitat suitability adds.** The same species in the same order, and
> the same days, windows and colour scale as the kernel-only figure, with habitat suitability now choosing among
> the cells the bird can reach: every origin cell spreads its own mass over the
> suitable cells **within its own reach**, so the surface is pulled onto land
> and onto the habitat of that species in that month, without being allowed to
> travel further than the kernel permits. The colour is still the probability
> that the **bird** is in the cell — no epidemiology in it. The 99 % radii in
> the row labels are those of these surfaces, over the same days 1–5, and read
> against the previous figure they are what the habitat model costs in reach.
> Read against the previous figure, the difference is what the habitat model
> contributes.

---

## `fig_showcase_set{A|B}_kernel_hsm_viremia.png`

Same grid, with the daily epidemiological weight.

> **The full chain: where an infectious bird is.** The habitat chain of the
> previous figure multiplied by the species' daily epidemiological weight
> P(s)·f(s,d) — the probability that an infected bird of that species exceeds
> the 6 log₁₀ PFU/mL viraemia threshold, times the share of its infectious
> period that falls on day d. The colour is therefore the probability that a
> bird is in the cell **and is infectious there that day**, on the same
> logarithmic scale as the two previous figures. The number in each panel's
> corner is that day's P×f; a grey panel is a day whose weight is zero — the
> bird is still flying (previous figures), it is simply not infectious yet or
> no longer. The row label gives the 99 % radius over the species' **infectious
> days** — first to last, which is why it reads "days 2–4" where the other two
> figures read "days 1–5": the bird travels for longer than the virus does,
> and the growth in brackets is over that shorter span, so it is smaller than
> the same species' growth in the two previous figures. The radii themselves
> are those of the habitat chain — the viraemic weight is one number a day and
> rescales the surface without moving it — so what this figure changes is
> which days are counted, not how far the surface goes on a given day.
> Day n is where the virus **is** on day n, not where it has been up to then.
> The viraemia curves are imputed and uncalibrated: the ordering of species is
> usable, the absolute level is not.

*If `--roost` is used, `fig_showcase_set{A|B}_roost_{case}.png` needs a legend of its
own: those panels are where the bird **sleeps** at the end of each day, which
is where the next day starts from, and they carry no viraemic weight.*

---

## `fig_urban_{site}.png`  (one legend, three sites)

Drawn by `fig_spillover_urban_arrival.R`, panels A–E, from `09`.

> **The virus arriving in town at {Site}.** All panels are the community
> surface of the full chain (movement kernel + habitat + viraemia +
> abundance), and the quantity drawn and measured is the **arrival
> probability**: the chance that at least one infectious bird of the community
> is in the cell that day, 1 − ∏ₛ(1 − pₛ). Settlement is GHS-SMOD, the EU/UN
> degree of urbanisation: *urban* is an urban centre (SMOD 30), *suburban* an
> urban cluster (21–23), *rural* 12–13; water and very low density are not
> counted.
> **(A)** the day maps, one per day after the detection, on a logarithmic
> colour scale shared with the other community figures; the red cross is the
> start pixel, the dark outline the settlement zones, and on the peak day the
> named towns of panel E are ringed in their bar colours.
> **(B)** the share of each day's surface that lies on urban, suburban and
> rural cells; the grey lines are the shares at which a town counts as reached
> (0.1, 1, 5 and 10 %). There is no single arrival date — what the text quotes
> is the first day the urban curve passes a line and whether it stays above it.
> **(C)** the same amounts undivided: the summed arrival probability over the
> urban and over the suburban cells.
> **(D)** the expected number of people living in a cell that an infectious
> bird reaches that day (the sum of probability × resident population, GHS-POP).
> It is an exposure figure, **not** a number of infections.
> **(E)** the named urban and suburban patches of the peak day, each bar the
> sum of the arrival probability over that town's cells — a sum, not a
> probability, so it may exceed 1.

---

## `fig_carriers_{site}.pdf`  (one legend, three sites)

Drawn by the same script, panel F, from `07`.

> **Which species carries the virus how far, at {Site}.** For each day (panels)
> and each distance band from the start pixel (bars), the share of that day's
> community surface contributed by each species: the eight species carrying the
> most over the whole window are named, the rest are summed as "other species".
> It is the decomposition of the community surface of the previous figure: the
> bars of **one panel**, over all its bands, sum to 100 % of that day's
> community surface, so a band's total height is how much of the surface is at
> that distance and the colours within it are who carries it there. A species
> high in a far band is the one whose movement kernel is long enough to reach
> it, which is not the same as being the most abundant.

---

## Not in the folder, and so without a legend here

- `fig_buildup_*.{png,pdf}` — the five superseded build-up figures of
  `fig_spillover_buildup.R`, drawn only with `--only=`. The current write-up
  does not include them; if one returns, it needs a legend added here.
- the pipeline's own sheets (`10`'s per-species files, `09`'s diagnostic
  sheet). They are read on their own and carry their settings in a subtitle.

## The two species sets

Each show-case figure exists **once per species set**, with the set in the file
name (`fig_showcase_setA_kernel.png`, `fig_showcase_setB_kernel.png`, …),
because the two sets are two different show cases: different birds, a
different start pixel and a different week. `10` keeps them apart on disk too,
in `spillover/results/show_case_setA/` and `show_case_setB/`.

- **set A** — *Ardea alba, Turdus merula, Hydroprogne caspia, Gyps fulvus,
  Gallinago gallinago, Calidris canutus*; pixel −6.337500 / 36.854167, week
  2023-07-26.
- **set B** — *Circus aeruginosus, Turdus merula, Gelochelidon nilotica, Gyps
  fulvus, Ardeola ralloides, Pernis apivorus*; pixel −6.329167 / 36.845833,
  week 2023-07-05.

The legends above hold for either: only the species named in the running text
change. Whichever set the document shows, say which one it is in the text —
the figure itself does not.
