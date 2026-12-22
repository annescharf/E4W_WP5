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
| 3 | `spillover/docs/how_it_works.md` | the method: what the model computes and why (`validation.md` has the numbers behind it, `limitations.md` what it does not do) |
| 4 | `collaboration/decision_log.md` | every decision, newest first: what was decided, by whom, and what it changed |
| 5 | `spillover/docs/open_questions.md` | what is **not** decided, and what the code assumes meanwhile (`answered_questions.md` holds the settled ones) |
| 6 | `spillover/scripts/README.md` | the pipeline itself: every script, the order, the settings, the run folders |
| 7 | `spillover/docs/for_collaborators.md` | the same model explained for partners who do not read code |

`spillover/docs/README.md` says which document holds what, and the folder has
two sub-folders: `kernels/` is the correspondence with the kernel developer
(`questions.md`, `answers_Nina.md`, `audit.md` — what the answers do and do not
settle), and `archive/` holds proposals that have been decided and the originals
of documents that were split up. Both are the record of what was asked and
answered: read the one that covers your question before asking it again, and
annotate rather than rewrite somebody's notes.

## 2. Where a new fact goes

| What you have | Where it goes | Form |
|---|---|---|
| A decision — anything where another option was possible | `decision_log.md`, new entry at the top | date, who decided, what, why, what changed |
| A question you cannot answer yourself | `open_questions.md`, a new numbered row | priority and **what the code assumes meanwhile** |
| An answer to one of those questions | move the row, with its number, to `answered_questions.md` | keep the question text; never delete a row |
| Why a line of code is the way it is | a comment on that line | one or two lines, the *why* only |
| A measurement that justifies a choice | `spillover/docs/validation.md`, and the numbers in the decision entry | numbers, not adjectives |
| Something you tried that did not work | `decision_log.md`, as a decision against it | so nobody tries it twice |

**Nothing is removed from the record.** A decision that is reversed gets a new
entry that says so and a line added to the old one; the old entry stays.
Open questions are closed by changing their status, never by deleting the row.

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
  `spillover/data/hsm_maps/2025/`, and say how big it is.
- **A run is identified by its hash**, not by a date: quote the `run_hash` and
  the `step_hash` (they are in every output folder and in `run_settings.csv`) so
  the other side knows exactly which settings produced the figure you are
  talking about. Run folders are not in git; the settings table in them is the
  only way to reconstruct a run, so quote it rather than describing it.

## 5. What the other side needs to be able to run anything

A fresh clone plus these folders from Globus (sizes as of 2026-12-21):

| Folder | Size | Needed for |
|---|---|---|
| `spillover/data/kernels/` | 1.1 GB | 04 onwards — nothing runs without it |
| `spillover/data/hsm_maps/2025/` | 34 GB | 03, 05, 07 — the suitability maps, one folder per run year |
| `spillover/data/abundance/` | 277 GB | 08 — the weekly eBird layers for 667 species. Only the week of the outbreak is read, so a subset transfer is worth arranging |
| `spillover/data/estimated_WNV_infection_parameters/` | 170 kB | 01 — the whole epidemiology; without it 07 onwards has no infectious windows and no weights |
| `spillover/data/ramsar/` | 244 MB | 03 — the wetland polygons |
| `spillover/data/ERProbaLLC2019Water/` | 954 MB | 03 — the wet start cells |
| `spillover/data/ghsl/` | 1.0 GB | 02, 10 — urban layers; or run 02, which downloads them |
| `spillover/data/grid_template_1km.tif` | 97 kB | 02 — the ~1 km grid; rebuilt from a suitability map if deleted |
| `spillover/data/europe/Europe.gpkg` | 1.3 MB | every map, and the land filter in 03 |
| `spillover/results/` | 3.3 GB | only to look at a finished run; everything in it can be rebuilt |

Sizes measured 2026-12-21; `spillover/data/README.md` says the same per folder,
with what each one is and where it came from. The abundance folder dominates the transfer and the
chain reads one week of it per run: `abundance_week()` names the exact file, so
ask for `{Genus_species}/weekly_index_{date}.tif` rather than the whole tree if
bandwidth is the constraint.

`spillover/` reads nothing from `hsm/`: the three HSM products it needs are the
copies listed above. Whoever works only on spillover does not need the habitat
suitability half of the repository at all.

## 6. The short version, for pasting into a new session

> Read `collaboration/working_together.md`, then `collaboration/decision_log.md`
> and `spillover/docs/open_questions.md` before editing anything. Record every decision we make in
> `decision_log.md` with today's date and who decided. Do not commit or push
> unless I say so. If something you need is undecided, say which open question
> it is and what you are assuming.
