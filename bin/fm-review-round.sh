#!/usr/bin/env bash
# fm-review-round.sh - close the ship <-> review loop from a completed review
# task's verdict, up to the home's review-round limit.
#
# Usage: fm-review-round.sh <review-task-id> [--max <rounds>]
#
# The flow is scout > ship > review: a ship task ships its work, a spawned
# review task (bin/fm-spawn.sh <id> <project> --review --base-branch <ship-branch>
# --review-of <ship-id>) verifies it and writes its verdict as the FIRST line of
# data/<review-id>/report.md, then this script drives the loop:
#
#   Verdict: verified          the ship task's work is signed off. Print the
#                              teardown step for the review task; exit 0. The
#                              ship task's own delivery posture (merge watch,
#                              local-only landing) proceeds as it already does.
#   Verdict: changes-requested steer the ship task through its steering inbox
#                              (bin/fm-send.sh) with the review's findings and
#                              the unaddressed human/automation comments, and
#                              record review_round=<N> on the ship task's meta.
#                              The ship worker fixes, pushes, and reports done
#                              again, and firstmate spawns the next review
#                              round the same way. When every round is spent,
#                              print the escalation and exit 3 instead: the
#                              loop stops and a captain decision is owed.
#   no report / no verdict     the review has not finished (or its worker went
#                              blocked); exit 2 with what was found.
#
# The limit is config/review-max-rounds (a whole number of changes-requested
# rounds, default 3) or --max <rounds>. Round counting is per ship task:
# every changes-requested verdict processed here increments review_round once,
# so a limit of 3 allows three fix rounds; the next changes-requested verdict
# after the limit escalates rather than steering a fourth.
# The steering message carries the findings section of the report verbatim
# (everything after the verdict line, bounded), so the fix round answers the
# evidence rather than a paraphrase; each comment-sourced finding keeps its
# comment URL so the fix replies where the feedback lives.
# Mechanics only: the captain-facing sentences (a needs-decision escalation,
# the sign-off report) are firstmate's own status protocol, guided by the
# review-rounds policy in AGENTS.md.
# Exit codes: 0 verdict processed; 2 review not finished; 3 rounds exhausted,
# escalation owed; 1 usage or record errors.
set -eu

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FM_ROOT="${FM_ROOT_OVERRIDE:-$(cd "$SCRIPT_DIR/.." && pwd)}"
FM_HOME="${FM_HOME:-${FM_ROOT_OVERRIDE:-$FM_ROOT}}"
STATE="${FM_STATE_OVERRIDE:-$FM_HOME/state}"
CONFIG="${FM_CONFIG_OVERRIDE:-$FM_HOME/config}"
DATA="${FM_DATA_OVERRIDE:-$FM_HOME/data}"
"$FM_ROOT/bin/fm-guard.sh" || true

usage() {
  echo "usage: fm-review-round.sh <review-task-id> [--max <rounds>]" >&2
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
esac
[ -n "${1:-}" ] || { usage; exit 1; }
ID=$1
shift
MAX_ROUNDS=
while [ "$#" -gt 0 ]; do
  case "$1" in
    --max)
      [ "$#" -ge 2 ] || { echo "error: --max requires a whole number of rounds" >&2; exit 1; }
      MAX_ROUNDS=$2
      shift 2
      ;;
    --max=*) MAX_ROUNDS=${1#--max=}; shift ;;
    *) echo "error: unknown argument '$1'" >&2; usage; exit 1 ;;
  esac
done
case "$MAX_ROUNDS" in
  '') ;;
  *[!0-9]*) echo "error: --max must be a whole number of rounds (got '$MAX_ROUNDS')" >&2; exit 1 ;;
esac
if [ -z "$MAX_ROUNDS" ]; then
  MAX_ROUNDS=$(grep '^review-max-rounds=' "$CONFIG/review-max-rounds" 2>/dev/null | tail -1 | cut -d= -f2- || true)
  case "$MAX_ROUNDS" in
    ''|*[!0-9]*) MAX_ROUNDS=3 ;;
  esac
fi

fail() { echo "fm-review-round: $*" >&2; exit 1; }

META="$STATE/$ID.meta"
[ -f "$META" ] || fail "task $ID has no task record in this home ($META)"
KIND=$(grep '^kind=' "$META" | tail -1 | cut -d= -f2- || true)
[ "$KIND" = review ] || fail "task $ID records kind '${KIND:-none}', not a review task"
SHIP_ID=$(grep '^review_of=' "$META" | tail -1 | cut -d= -f2- || true)
[ -n "$SHIP_ID" ] || fail "task $ID records no review_of= ship task; spawn it with --review-of <ship-id> so the loop has a subject"
SHIP_META="$STATE/$SHIP_ID.meta"
[ -f "$SHIP_META" ] || fail "the review's ship task $SHIP_ID has no task record in this home ($SHIP_META)"

REPORT="$DATA/$ID/report.md"
if [ ! -f "$REPORT" ]; then
  echo "fm-review-round: task $ID has no report yet at $REPORT; the review has not finished" >&2
  exit 2
fi
VERDICT=$(head -n1 "$REPORT")
case "$VERDICT" in
  "Verdict: verified") ;;
  "Verdict: changes-requested") ;;
  *)
    echo "fm-review-round: task $ID's report does not open with 'Verdict: verified' or 'Verdict: changes-requested' (got '${VERDICT:-an empty first line}'); the review has not finished" >&2
    exit 2
    ;;
esac

# Findings = the report after its verdict line, bounded so one steering record
# stays readable: the full report stays at the pointer below.
FINDINGS=$(tail -n +2 "$REPORT")
if [ "$(printf '%s' "$FINDINGS" | wc -c)" -gt 4000 ]; then
  FINDINGS=$(printf '%s\n' "$FINDINGS" | head -c 4000)
  FINDINGS="$FINDINGS
[... findings truncated; the full report is at $REPORT]"
fi

if [ "$VERDICT" = "Verdict: verified" ]; then
  echo "verified: review $ID signs off ship task $SHIP_ID's work."
  echo "Next: bin/fm-teardown.sh $ID - the review task is done; the ship task keeps its own delivery posture (merge watch or local-only landing)."
  exit 0
fi

ROUND=$(grep '^review_round=' "$SHIP_META" | tail -1 | cut -d= -f2- || true)
case "$ROUND" in
  ''|*[!0-9]*) ROUND=0 ;;
esac
NEXT=$((ROUND + 1))
if [ "$ROUND" -ge "$MAX_ROUNDS" ]; then
  echo "escalation owed: ship task $SHIP_ID has spent its $MAX_ROUNDS review fix round(s) (review_round=$ROUND) and review $ID still requests changes." >&2
  echo "The loop stops here instead of steering round $((MAX_ROUNDS + 1)). Report the findings to the captain as a needs-decision (full report: $REPORT), and either accept the branch as-is or raise the limit with config/review-max-rounds before another round." >&2
  exit 3
fi

# Record the round on the ship task's meta under its own per-task lock, the
# same rewrite-through-temporary pattern bin/fm-pr-check.sh uses, so a
# concurrent writer never loses the round count.
# shellcheck source=bin/fm-wake-lib.sh
. "$SCRIPT_DIR/fm-wake-lib.sh"
META_LOCK=$(fm_meta_lock_path "$SHIP_META") || fail "cannot derive the meta lock for $SHIP_META"
fm_lock_acquire_wait "$META_LOCK"
META_TMP=$(mktemp "$STATE/.fm-review-round-meta.XXXXXX") || fail "mktemp failed"
awk -F= '$1 != "review_round"' "$SHIP_META" > "$META_TMP" || { rm -f -- "$META_TMP"; fail "could not rewrite $SHIP_META"; }
printf 'review_round=%s\n' "$NEXT" >> "$META_TMP"
chmod 0600 "$META_TMP"
mv "$META_TMP" "$SHIP_META"

# Steer the ship worker. The worker is asleep on its done line, so the inbox
# record is the durable delivery; the doorbell is best-effort.
"$FM_ROOT/bin/fm-send.sh" "$SHIP_ID" "Review round $NEXT requested changes (review task $ID, verdict: changes-requested). Fix the findings below, push to your branch, and report done again; firstmate will spawn the next review round.

$FINDINGS" || fail "could not steer ship task $SHIP_ID (fm-send failed); the round was NOT recorded as delivered - resolve the fm-send failure and re-run this script"
echo "round $NEXT: steered ship task $SHIP_ID with review $ID's findings (limit $MAX_ROUNDS; meta review_round=$NEXT)."
echo "Next: when the ship worker reports done again, spawn the next review round the same way: bin/fm-brief.sh <new-review-id> <project> --review --base-branch <ship-branch> then bin/fm-spawn.sh <new-review-id> <project-dir> --review --base-branch <ship-branch> --review-of $SHIP_ID."
