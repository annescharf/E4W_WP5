# Working on this together — two people, two AI assistants

*Written 2026-12-21. Applies to the whole project, `hsm/` and `spillover/`
alike. Read it before touching anything, and tell your assistant to read it.*

Two of us work on this model, each with our own Claude Code session on our own
machine. Neither session sees the other's conversation. Everything one side
decides, assumes or rules out is lost to the other unless it is **written into
this repository**, so the repository — not the chat — is the shared memory.

This document says where that memory is, what belongs in which file, and what an
assistant must do to keep it true.

---

## 1. Read these, in this order

Before changing code or answering a question about the model:

| # | File | What it gives you |
|---|---|---|
| 1 | `CLAUDE.md` (top level) | the house rules: never commit or push unasked, how code is written, what the credentials are |
| 2 | `README.md` (top level), then `spillover/README.md` or `hsm/README.md` | what the two pipelines are, where data lives, what goes to Globus |
| 3 | the header of the script you are about to touch | the method, per step: what it computes, its inputs and outputs, and the assumptions it makes. The first build's `how_it_works.md`, `validation.md` and `limitations.md` describe that build and are in `spillover/archive/docs/` |
| 4 | `collaboration/decision_log.md` | every decision, newest first: what was decided, by whom, and what it changed |
| 5 | `spillover/docs/open_questions.md` | what is **not** decided, and what the code assumes meanwhile. It ends with **Loose ends**, the residues of answered questions, which live nowhere else |
| 5b | `spillover/docs/answered_questions.md` | what **is** decided, one row each, with who answered it and when. **Changed 2026-12-28**: answered rows used to stay in file 5 and had grown to two thirds of it, burying the open ones. They now move here, whole — number, question text and measurements — the moment they are answered. **A number lives in exactly one of 5 and 5b; if it is not in one, look in the other.** The first build's own `answered_questions.md` is a different file, in `spillover/archive/docs/` |
| 6 | `spillover/scripts/README.md` | the pipeline itself: every script, the order, what each needs and writes |
| 7 | `spillover/README.md` | the model in one page, for someone who will not read the code |

`spillover/docs/` holds `open_questions.md` and `answered_questions.md`,
`question_species_dependence.md` (a briefing on the one answered question that
still needs input from outside the project, 7.18), `rebuild_plan.md`, the
synthetic-species documents and `kernels/`, the correspondence with the kernel
developer (`questions.md`, `answers_Nina.md`, `audit.md` — what the answers do
and do not settle). The first build's documents, including its own `README.md`
and `answered_questions.md`, are in `spillover/archive/docs/`. All of it is the
record of what was asked and answered: read the one that covers your question before asking it again, and
annotate rather than rewrite somebody's notes.

## 2. Where a new fact goes

| What you have | Where it goes | Form |
|---|---|---|
| A decision — anything where another option was possible | `decision_log.md`, new entry at the top | date, who decided, what, why, what changed |
| A question you cannot answer yourself | `open_questions.md`, a new numbered row | priority and **what the code assumes meanwhile** |
| An answer to one of those questions | **move the row to `answered_questions.md`** (changed 2026-12-28), status ✅, with who answered it, when, and the number behind it | keep the question text and the row's number verbatim; never shorten a row and never delete one. If the answer leaves a residue, add it to **Loose ends** at the end of `open_questions.md` so closing a row cannot quietly close its remainder |
| Why a line of code is the way it is | a comment on that line | one or two lines, the *why* only |
| A measurement that justifies a choice | the decision entry itself, and the question's row if it rests on one | numbers, not adjectives |
| Something you tried that did not work | `decision_log.md`, as a decision against it | so nobody tries it twice |

**Nothing is removed from the record.** A decision that is reversed gets a new
entry that says so and a line added to the old one; the old entry stays. An
answered question is closed by **moving** its row to `answered_questions.md`
with its status changed (the rule changed on 2026-12-28) — never by deleting it
and never by shortening it.

**If you do shorten one, say so where the row now lives.** This happened on
2026-12-28: twelve rows lost text in the move while three headers said none
had, which an external review caught the same day. The remedy used — and the
one to use again — is to reproduce the row's previous text verbatim rather than
to rewrite it from memory: see the appendix of `answered_questions.md`.

## 3. What an AI assistant must do

If you are an assistant working in this repository, these are instructions to
you, not background reading:

1. **Read section 1 before your first edit of a session** — at minimum
   `decision_log.md` and `open_questions.md`. The other side may have decided
   something yesterday that makes your plan wrong.
2. **Check the open questions before you assume anything.** If what you are
   about to do depends on an open question, say which one, say what you are
   assuming, and write the assumption into the code as a comment and into the
   question's "current code" column.
3. **Record every decision the person makes in `decision_log.md`, in the same
   session it is made**, including decisions to *not* do something and
   decisions that only live in your conversation so far. Name the person who
   decided. If you decided it yourself because nobody said otherwise, write
   that: "assistant's default, not confirmed".
4. **Never commit or push unless you are told to in that session.** Both
   CLAUDE.md files say so. When you have changes worth sharing, list them and
   ask.
5. **Never force-push, never rewrite history, never edit another person's
   entries** in the log or the questions. Add your own underneath.
6. **Keep the docs true to the code.** If you change a script's inputs, outputs
   or numbering, update `spillover/scripts/README.md` in the same edit. A doc
   that lies is worse than no doc.
7. **Say what you did not do.** Report skipped steps, failed tests and
   unverified claims plainly, in the chat and, if they matter, in the log.
8. **Data never goes into git.** `data/` and `results/` live on Globus, `local/`
   stays on the machine. If you need a file the other side has, name it exactly
   so they can transfer it.
9. **When you finish a piece of work, write the handover**: what changed, what
   has to be re-run, what is now open. Put it in the log entry, not only in the
   chat your colleague cannot see.

## 4. How the two sides exchange work

- **Through git, one branch per person or per task.** `main` is what both sides
  agree on. Push your branch, tell the other side its name, and let them pull —
  do not push to the other side's branch.
- **Re-read `main` before starting**: `git fetch && git log --oneline main` is
  the cheapest way to see what the other side decided since you last looked.
- **One commit per decision or per defect**, with the observed output in the
  message, so `git log --grep` answers "why is this like this?".
- **Data is transferred through Globus, not git.** When your change needs a file
  the other side does not have, name the exact folder, e.g.
  `spillover/data/hsm_maps/2023/`, and say how big it is.
- **A run is identified by its output folder and the `run_settings.csv` beside
  it** — `results/spread/{Site}__p{lon}_{lat}/`, `results/community/{Site}__…/`.
  Quote the site, the pixel, `--date=`, `hsm_set` and `max_tail_km` from that
  file, so the other side knows exactly which settings produced the figure you
  are talking about. Results are not in git; that settings table is the only way
  to reconstruct a run, so quote it rather than describing it. *(Corrected
  2026-12-28: this said "a run is identified by its hash, quote `run_hash` and
  `step_hash`". The rebuilt chain has no hashes and no run folders —
  `spillover/README.md` says so — so the instruction could not be followed.)*

## 5. What the other side needs to be able to run anything

A fresh clone plus these folders from Globus (sizes as of 2026-12-22):

| Folder | Size | Needed for |
|---|---|---|
| `spillover/data/kernels/` | 1.1 GB | 02, 04, 05, 06, 07 — nothing runs without it |
| `spillover/data/hsm_maps/2023/` | 34 GB | 02, 05, 06, 07 — the suitability maps, one folder per set. **The 2023 set is the default since 2026-12-28**; `2025/` is a second set of the same size, needed only for `--hsm-set=2025` |
| `spillover/data/abundance/` | 277 GB | 02 and 05 — the weekly eBird layers for 667 species. Only the week of the outbreak is read, so a subset transfer is worth arranging |
| `spillover/data/estimated_WNV_infection_parameters/` | 170 kB | 03 — the whole epidemiology; without it 05, 06 and 07 have no infectious windows and no weights |
| `spillover/data/ramsar/` | 244 MB | nothing in the live chain — context only; 05 starts from `sample_areas.gpkg` |
| `spillover/data/ERProbaLLC2019Water/` | 954 MB | 05 — the eligible start cells |
| `spillover/data/ghsl/` | 1.0 GB | 01 crops them for 08 and 09; or run 01, which downloads them |
| `spillover/data/grid_template_1km.tif` | 97 kB | 01, 05, 06, 07 and `00_urban_functions.R`, through `grid_template()`; rebuilt from a suitability map if deleted |
| `spillover/data/sample_areas.gpkg` | 106 kB | 05 — the three wetland polygons the start pixels are chosen inside; nothing runs without it |
| `spillover/data/europe/Europe.gpkg` | 1.3 MB | every script that draws a map: 05, 06, 07, 08, 09 |
| `spillover/results/` | 2.2 GB (2026-12-28) | only to look at a finished run; everything in it can be rebuilt |

Sizes measured 2026-12-22; `spillover/data/README.md` says the same per folder,
with what each one is and where it came from. The abundance folder dominates the transfer and the
chain reads one week of it per run: `abund_file()` in `05_start_pixels.R` names
the exact file. The two deliveries are named differently — competence is
`{Genus_species}/weekly_index_{date}.tif`, prevalence is
`{Genus_species}/{ebird_code}_abundance_median_{date}_index_avg.tif` — so ask
for both patterns rather than the whole tree if bandwidth is the constraint.
*(Corrected 2026-12-28: this named a function `abundance_week()` that does not
exist, and only the competence pattern.)*

`spillover/` reads nothing from `hsm/`: the three HSM products it needs are the
copies listed above. Whoever works only on spillover does not need the habitat
suitability half of the repository at all.

## 6. The short version, for pasting into a new session

> Read `collaboration/working_together.md`, then `collaboration/decision_log.md`
> and `spillover/docs/open_questions.md` before editing anything — and
> `spillover/docs/answered_questions.md` if a numbered question is not in the
> open one, because that is where the settled rows live. Record every decision
> we make in `decision_log.md` with today's date and who decided. Do not commit or push
> unless I say so. If something you need is undecided, say which open question
> it is and what you are assuming.
