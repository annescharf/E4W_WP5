# `spillover/docs/` — what is written down, and where

One job per file, and each fact has **one** home; everything else links to it.
If you are about to write something down, this table says where it goes.

| File | Its one job | Write here when… |
|:--|:--|:--|
| [`how_it_works.md`](how_it_works.md) | the method: what the model computes and why | the model itself changes |
| [`start_surfaces.md`](start_surfaces.md) | where each day starts from: the day-0 start surface (07's wet cells, check_10's one pixel, check_11's wetland) and the roost chain every later day is convolved from | the start surface or what a day is convolved from changes |
| [`roosts.md`](roosts.md) | what a "roost" is: the definition inherited from the kernel developer, how "stayed" is decided, and the nocturnal-species gap | the roost definition or `stay_km` changes |
| [`validation.md`](validation.md) | what was measured: test runs, comparisons, checks | you have a number from a run |
| [`limitations.md`](limitations.md) | what the model does not do, decided and accepted | you accept a shortcoming rather than fix it |
| [`open_questions.md`](open_questions.md) | what is undecided, and what the code assumes meanwhile | you hit a choice nobody has made |
| [`answered_questions.md`](answered_questions.md) | the questions that are settled, keeping their numbers | a question in the list is answered |
| [`for_collaborators.md`](for_collaborators.md) | the same model for partners who do not read code; renders to HTML/PDF | the explanation for partners needs updating |

Two things live **outside** this folder on purpose:

- **how to run the scripts** — arguments, outputs, run folders, settings:
  [`../scripts/README.md`](../scripts/README.md);
- **who decided what, when and why**:
  [`../../collaboration/decision_log.md`](../../collaboration/decision_log.md).

And two sub-folders:

- [`kernels/`](kernels/) — the correspondence with the kernel developer, kept as
  written: `questions.md`, `answers_Nina.md`, `audit.md` (what the answers do and
  do not settle), `files_needed.md`, `files_needed_Nina.md`. Do not rewrite
  somebody's notes; annotate them.
- [`archive/`](archive/) — documents that were split up or superseded, kept whole:
  the proposals that have since been decided (`community_dispersal_approach.md`,
  `urban_arrival_proposal.md`, `decisions_due_full_kernel_set.md`) and the
  originals of the three documents reorganised on 2026-12-21
  (`pipeline_steps.md`, `decided_steps.md`, `pipeline_for_collaborators.md`).
  Nothing is edited there except a banner at the top saying what superseded it
  and when; the text itself is the record.

`decided_steps.md` and `pipeline_steps.md` are two-line stubs pointing at what
replaced them, because other documents and older links still name them.

The `.html` files beside the markdown are **renderings** (knitted from the `.md`
of the same name, for people who do not read markdown). They are not edited by
hand and are not in git; re-knit them after changing a document, or delete them.
