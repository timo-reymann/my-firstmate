---
name: invoke-cleaner
description: >-
  Clean up this home when the captain invokes /invoke-cleaner: tear down finished workers, archive Done backlog rows and ask the captain about the open rows in groups, remove Firstmate-owned temporary leftovers, then give a short overview and tell the captain to run /compact.
user-invocable: true
metadata:
  internal: true
  version: 1.2.0
---

# invoke-cleaner

`bin/fm-clean.sh` does every deterministic part: it finds, checks eligibility, and acts through the owner scripts.
You supply judgment only: what to ask the captain, and how to word the overview.
Never find, delete, close, or tear down anything yourself, and never work around a skip or a refusal.
Read `bin/fm-clean.sh --help` for the record format and the exact eligibility rules.

Run this only in a session that holds the session lock; a read-only session stops and says why.

## Steps, in this order

All slow work runs in step 2, before the first question.
From the first question to the last, run no command and read nothing.

1. Make one record file for the run: `run=$(mktemp "${TMPDIR:-/tmp}/invoke-cleaner.XXXXXX")`.
2. **Clean and gather.** Run these three in one command, with the longest timeout the tool allows:
   - `bin/fm-clean.sh crew --apply --record "$run"`
   - `bin/fm-clean.sh backlog --apply --record "$run"`
   - `bin/fm-clean.sh tmp --apply --record "$run"`

   The invocation is the captain's go for the finished workers, because the script tears down only landed, finished work.
   It does so through `bin/fm-teardown.sh` without `--force`.
   A `skip` or `refused` line is final for this run; never retry it with `--force` or by hand.
   The backlog command archives the Done rows beyond the configured recent-Done retention and prints every open row, each with its project and the recorded reason it is open.
3. **Ask about the open rows in groups.** Put every open row in exactly one group, by project (`repo=`) first, else by theme.
   Merge small leftovers into one mixed group, and split a group of more than eight rows.
   Each group is one question; put up to four questions in one AskUserQuestion call, and make further calls only for further groups.
   The question text stands alone: it numbers each row, names it by its title, and says in plain words why it is still open.
   The options are these, and each option's description names exactly the rows it acts on:
   - **Keep all** - every row in the group.
   - **Hold all until a date** - every row in the group.
   - **Close all** - the rows not marked `live` (that work is still running).
   - **Dispatch all** - the queued rows with no `blocked-by` flag.

   Leave out an option that would act on no row; a row an option does not name is kept.
   Tell the captain in the question that a typed answer can treat rows differently, for example "close 2, hold 3 until a date, keep the rest".
   An answer covers only the rows it names, so keep any row it leaves unclear.
   If a hold still lacks a date or reason, or a close lacks a reason, ask for all of them together in one last call.
   If the captain says to stop, keep every row not yet answered.
4. **Apply the answers.** Run one `bin/fm-clean.sh decide <id> <choice> --apply --record "$run"` per row, all in one command.
   Add `--reason <text>`, `--until YYYY-MM-DD`, or `--words-file <path>` as the choice needs.
   For a row flagged `held=captain`, close and dispatch need the captain's own words in `--words-file`.
   Write one file per such row: the row's title, then the captain's exact answer, meaning the chosen option and any text they added.
   Never close a captain-held row on your own words or on a default.
   A `dispatch` record hands the row to the normal dispatch intake in `AGENTS.md` section 7; run that intake next.
5. **Overview.** Run `bin/fm-clean.sh overview --record "$run"`.
   Turn its output into one short captain-facing message in the `AGENTS.md` section 9 style.
   Lead with outcomes, use no internal terms, and name task ids only when the captain needs them.
   Cover what was cleaned up, what was left and why, what left the backlog, and what the captain decided.
   Add the space freed and what is still open.
   End the message by telling the captain to run `/compact` to clear the conversation context.
   Never run `/compact` yourself.
   Remove the record file afterwards.

## Versioning

`metadata.version` is this skill's semantic version, and it covers this file and `bin/fm-clean.sh` together.
Bump it in the same commit as the change.
Bump the patch for wording or a fix that keeps behavior, and the minor for a new step, choice, or option.
Bump the major when a step may change or remove something it did not before.
