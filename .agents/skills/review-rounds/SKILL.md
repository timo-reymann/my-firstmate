---
name: review-rounds
description: Load when a review task reports completion, or when deciding to run a ship > review fix loop.
user-invocable: false
metadata:
  internal: true
---

# Review rounds (scout > ship > review)

A review task verifies the work a ship task already shipped on its branch. Its deliverable is a verdict as the FIRST line of `data/<id>/report.md`: `Verdict: verified` or `Verdict: changes-requested`, with findings below — including any unaddressed review comment from a human or from automation (bot accounts, CI) on the shipped pull request.

When a review reports completion:

1. Read the verdict from the report. Do not paraphrase it: the verdict line and the findings are the loop's data.
2. Process it through `bin/fm-review-round.sh <review-id>`:
   - **verified** — the script says so; tear the review task down with `bin/fm-teardown.sh <review-id>` and let the ship task's own delivery posture (merge watch, local-only landing) proceed. Report the sign-off to the captain as part of the ship task's outcome, not as a separate deliverable.
   - **changes-requested** — the script steers the ship worker with the findings verbatim and records `review_round=<N>` on the ship task's meta. The ship worker fixes, pushes, and reports done again; then dispatch the next review round the same way: `bin/fm-brief.sh <new-review-id> <project> --review --base-branch <ship-branch>` and `bin/fm-spawn.sh <new-review-id> <project-dir> --review --base-branch <ship-branch> --review-of <ship-id>`.
   - **exit 3 (rounds exhausted)** — the loop has hit `config/review-max-rounds` (default 3). Do not spawn another round: report the findings to the captain as a needs-decision, with the full report path, and either accept the branch as-is or ask the captain to raise the limit before another round.
   - **exit 2 (no report / no verdict)** — the review has not finished; treat it like any unfinished task under supervision.

Bounds and posture:

- A review task is a report deliverable with a scratch worktree, exactly like a scout: no branch, no push, no PR, and never a fix. A review that starts fixing has left its kind; steer it back or relaunch it.
- Automation reviews (bot reviewers such as CodeRabbit) lag the push, so a review waits out a still-pending one instead of racing it, and a bot that never posts blocks the verdict rather than counting as approval: the review brief's Definition of done owns those bounds.
- One review task verifies one ship task at a time (`--review-of`); the loop never grows sideways by steering scouts or other reviews.
- This loop is the sanctioned review pipeline and its round limit is the bound that keeps it from stacking endless manual reviews. A captain-ordered separate review or audit outside this loop follows section 7's rules as before.
- A review round applies to pushed-branch delivery (`direct-PR`, `no-mistakes`): the review worktree resets to `origin/<ship-branch>`. A `local-only` ship's branch is not published, so it has no review subject — do not spawn a review for one.
