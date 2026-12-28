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

The third file of the record is per pipeline and stays with it:
[`spillover/docs/open_questions.md`](../spillover/docs/open_questions.md) — what
is **not** decided, and what the code assumes meanwhile; the questions already
settled keep their row and their number, with a ✅ and who answered them.

## The rule in one line

A decision that exists only in a chat does not exist. Write it in
`decision_log.md`, in the session it is made, with the date and who decided.

## For a new session, paste this

> Read `collaboration/working_together.md`, then `collaboration/decision_log.md`
> and `spillover/docs/open_questions.md` before editing anything. Record every
> decision we make in `decision_log.md` with today's date and who decided. Do
> not commit or push unless I say so. If something you need is undecided, say
> which open question it is and what you are assuming.

The top-level `CLAUDE.md` says the same in short, so an assistant started in
this repository is told before its first edit.
