# The rebuild: what the new chain is meant to be

> **SUPERSEDED. Historical: read it as what was intended on 2026-12-23, never
> as a description of the chain** (banner rewritten 2026-12-28, after an external
> review found the old one still too generous to this file). The script list in
> section 2 below is almost entirely wrong now: of the eleven numbered scripts it
> plans, `00_chain_functions.R`, `05_case_species.R`, `06_species_days.R`,
> `07_species_weights.R`, `08_community_surface.R`, `09_urban_arrival.R`,
> `10_run_summary.R` and `11_result_figures.R` were never made under those names,
> `02_download_layers.R` is now `01`, `01_epi_parameters.R` is now `03`, and the
> planned `03_kernel_step_stats` / `04_species_pool` became `04_kernel_steps.R`
> and `05_start_pixels.R` (the species pool *and* the pixel choice, which this
> plan did not anticipate). What was built is 00-09 with four variants in 06 and
> five in 07, plus the urban-arrival pair 08/09, none of which is in this plan.
> **Section 4 item 5 is not merely stale, it is reversed** — see the note on it.
> For what exists and in what order it runs, read `../scripts/README.md`.

*Written 2026-12-23. A **plan**, not a decision — nothing in `scripts/` exists
yet. Anne Scharf is building it script by script, asking as she goes; this file
is here so the shape agreed on day one is not re-derived from scratch next
session. Where the plan rests on something undecided, the row says so and the
question is in [`open_questions.md`](open_questions.md).*

The first build is in [`../archive/`](../archive/README.md), unchanged, with its
own README indexing every script and document. Nothing below is written from
zero: the "from" column names what each new script is built out of.

---

## 1. The aim, as `CLAUDE.md` now states it

- One **pixel** of a wetland, at 3–4 selected places, with a monofocal WNV
  detection. The birds of that pixel's community are infected and carry the
  virus outwards; at some point it reaches an urban area with probability X.
- The output is the **probability of the virus arriving in the surrounding
  pixels**, and how that evolves over days — the number of days set by each
  species' viraemic response.
- Only species with **all four**: kernel, habitat suitability, abundance,
  viraemic response.
- **Selected contrasting species first** (differing in movement and roost
  fidelity), then the **whole community**.
- Kernels as **convolution**.

What that changes against the first build:

| | first build | now |
|---|---|---|
| start | every wet cell of a Ramsar site (209 at Doñana) | **one pixel** |
| species | kernel + suitability map (99); abundance was a weighting | **intersection of all four** |
| weightings | two, compared (`step1` vs `ap`) | **one** |
| presentation | one community result | **contrasting species, then the community** |

## 2. The chain

| new script | built from | what it does, and what changes |
|---|---|---|
| `00_settings.R` | old `00_settings.R` | `sites` becomes **places**: name, lon, lat, date. The Ramsar/PROBA wet-cell block, `start_weight`, `site_id`/`site_pattern`, `--weights=` and the Esri urban settings all go. Run hashing, run folders (`run_role`, `resolve_run()`, `write_run_settings()`), `hsm_grid()`, `abundance_week()` / `abundance_file_any()`, `read_epi()` / `epi_days()` / `epi_weights()` carry over whole. `start_tag()` moves into the run-folder name, because the coordinate now *is* the model |
| `00_kernel_functions.R` | same | kept almost entire: `kernel_matrix()`, `conv_fft()`, **`conv_day()` with the reachable-set normalisation**, `F_trunc`/`q_trunc`, `kernel_radius()`, `read_fits()`, and the one probability colour scale. Drops `select_site()` (replaced by one `cellFromXY()`) and `weight_label()` |
| `00_chain_functions.R` | `00_start_chain_functions.R` | the single-pixel machinery, written 2026-12-23 for `check_10`. `run_chain()` switches from `conv_day_kernel()` to `conv_day()`, so habitat suitability comes back into the day. `spread_stats()` loses its `near_q*` half (one start cell), `dist_to()` already measures from a point |
| `01_epi_parameters.R` | unchanged | the viraemic window per species and `W(s,d) = P·I·f`. The cleanest carry-over in the set: it touches nothing that changed |
| `02_download_layers.R` | reduced | GHSL SMOD + population only; the Ramsar and PROBA downloads go with the wet-cell layer |
| `03_kernel_step_stats.R` | old `04` | unchanged. It produces both contrast axes — `q999_step_km` (movement) and `stay_share` (roost fidelity) — and the observed roost-displacement benchmark the chain is validated against |
| `04_species_pool.R` | old `14` | **promoted from inventory to gate.** It already computes the four-way intersection per species per month and already bridges the taxonomy with 01's synonym list, which `kernel_species()` never did. Adds the "defined at *this* pixel" test. Measured on the archived run: 69 of 191 kernel species have all four in every month May–October, 13 partially, 109 never |
| `05_case_species.R` | `check_9` | the same greedy rule — one species per corner of movement × roost fidelity, none taking two corners — with the pool restricted to `04`. Note the current four do **not** survive that: *Tetrax tetrax* and *Numenius phaeopus* are not in the 69 |
| `06_species_days.R` | old `07` + `check_10` | the chain from one pixel, per species, per day: `roost_d = roost_{d-1} ⊛ K_roost`, `reach_d = roost_d ⊛ K_move`, next day from the roost, never from the reach |
| `07_species_weights.R` | old `08` | one weighting, read at the pixel. The `status` ladder survives, but a species that fails it is now excluded by `04` rather than carried at weight 0 |
| `08_community_surface.R` | old `09` | `C_n = Σ_s weight_{s,n} · W_{s,n}`, the envelope, and the per-species contribution by distance band |
| `09_urban_arrival.R` | old `10` | unchanged but for the distance origin, which becomes the detection pixel — a cleaner number than "distance to the nearest wet cell" |
| `10_run_summary.R` | old `11` | the panel validating the modelled chain against the observed roost displacement survives verbatim; it is start-surface independent |
| `11_result_figures.R` | old `12` | fig 1 — a map per day with 50 % and 90 % containment outlines — is the deliverable figure, and is almost literally what the aim asks for |

## 2b. Scripts that exist already, outside the chain

Written 2026-12-23, before the chain, because understanding the convolution
came first. Neither is a pipeline step and neither sources `00_settings.R`, so
both run before the chain exists.

| script | what it does |
|---|---|
| `04_kernel_steps.R` | one row per delivered species: step and roost-displacement quantiles, `stay_share`, and the lognormal `sdlog` each species' tail implies → `spillover/results/kernels/kernels_ranges.csv` (named `real_kernel_ranges.csv` in this plan; renamed when it was built). It is where any claim about "what is realistic" is checked |
| `side_synthetic_kernels.R` | eight invented species (six in this plan) with a known truth, each parameter an extreme measured by the script above, in the shape of `data/kernels` → `spillover/local/kernels_synthetic/` |

**Retired:** `03_ramsar_wetlands.R`, `05_kernel_day1_surface.R`,
`13_compare_weighting.R`, `check_1`–`check_4`, `check_8`, and the whole
`--weights=` apparatus (`weight_tag()`, `weight_label()`, `weights_file(w=)`,
08's two-file loop).

**Kept as checks:** the convolution validation (old `06` — *more* relevant now,
since a point source is the exact case `conv_fft` was verified on), the roost
chain against observed displacement (`check_6`), the `stay_km` sweep
(`check_7`), the synthetic kernels with a known truth (`check_12`), and
`check_11` demoted to a sensitivity test: what does spreading the start over a
patch change?

## 3. Two things settled by reading, not by choosing

**`05` does not come back as a script.** It normalises day 1 globally
(`P·suit / Σ`), while `07` uses the reachable-set normalisation decided on
2026-12-21. The two agreed to 9.3 × 10⁻¹⁰ at Doñana only by coincidence of a
wetland-wide start; from a single pixel they will not, because the Z-division
matters most when the origin mass sits on few cells. Day 1 goes through the same
`conv_day()` as every other day.

**The step1-vs-abundance comparison ends.** The aim names one species set and
one weighting. That retires the "second step" of the original project plan, and
with it script 13 — recorded in the decision log, not silently dropped.

## 4. What the rebuild must not re-derive

From `collaboration/decision_log.md`, with the numbers in
`../archive/docs/validation.md`:

1. **Convolution, not 1000 random starting points** (2026-12-15).
2. **Suitability is a choice among reachable cells**, `Z = w ⊛ K` (2026-12-21) —
   the comment above `conv_day()` warning against global renormalisation is the
   single most important piece of method knowledge in the archive and should be
   carried over verbatim.
3. **`sl_` is a reachability envelope**, not a displacement (kernel developer,
   2026-12-16) — hence the two-level roost + excursion chain.
4. **Only kernels fitted from real tracking data** (2026-12-15).
5. ~~**`K_move` is recovered algebraically** from `K_roost`, not built twice: for
   the long-step case a second 1000 km kernel costs more than the whole figure.~~
   **REVERSED 2026-12-23, struck here 2026-12-28.** The algebraic recovery
   divides by `1 - stay` and blows up as `stay` approaches 1, so
   `00_kernel_functions.R:93-106` builds the excursion kernel directly with
   `kernel_pair()`. Do not reinstate this: it is the one item in this list that
   would reintroduce a bug rather than re-derive a decision.

## 5. Open, and deliberately not answered yet

Four questions were put on 2026-12-23 and deferred — *"ask the question later
again when relevant"* — to be taken as each script is built. They are rows
[1.6, 3.15, 3.8 and 4.12](open_questions.md), and the scripts they block are
named there. Nothing in `scripts/` should quietly assume an answer to any of
them.
