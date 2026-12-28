# Collaboration — how this project keeps one record

Two people work on E4W, each with their own Claude Code session on their own
machine, and neither session sees the other's conversation. Everything one side
decides, assumes or rules out is lost to the other unless it is written into
this repository. **This folder is that written record**, for both pipelines
(`hsm/` and `spillover/`).

| File | What it is | When you read it |
|---|---|---|
| [`working_together.md`](working_together.md) | the handbook: what to read, where a new fact goes, what an AI assistant must do, how the two sides exchange work through git and Globus, and which data folders a colleague needs | once, before your first edit — and tell your assistant to read it |
| [`decision_log.md`](decision_log.md) | every decision, newest first: what was decided, by whom, why, and what it changed. Reversals are new entries; nothing is deleted | at the start of every session, and whenever a decision is made |

The third and fourth files of the record are per pipeline and stay with it:
[`spillover/docs/open_questions.md`](../spillover/docs/open_questions.md) — what
is **not** decided, and what the code assumes meanwhile — and
[`spillover/docs/answered_questions.md`](../spillover/docs/answered_questions.md)
— what is. A question keeps its row and its number for ever; when it is
answered the row **moves** to the second file whole, with a ✅ and who answered
it (changed 2026-12-28, when the settled rows had grown to two thirds of the
open file). A number is in exactly one of the two: if it is not in one, look in
the other.

## The rule in one line

A decision that exists only in a chat does not exist. Write it in
`decision_log.md`, in the session it is made, with the date and who decided.

## For a new session, paste this

> Read `collaboration/working_together.md`, then `collaboration/decision_log.md`
> and `spillover/docs/open_questions.md` before editing anything — and
> `spillover/docs/answered_questions.md` if a numbered question is not in the
> open one, because that is where the settled rows live. Record every
> decision we make in `decision_log.md` with today's date and who decided. Do
> not commit or push unless I say so. If something you need is undecided, say
> which open question it is and what you are assuming.

The top-level `CLAUDE.md` says the same in short, so an assistant started in
this repository is told before its first edit.
