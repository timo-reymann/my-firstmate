#!/usr/bin/env bash
# Behavior tests for the review agent kind: bin/fm-brief.sh --review scaffolds
# the verdict contract, bin/fm-spawn.sh accepts --review with the required
# --base-branch and --review-of linkage, and bin/fm-review-round.sh closes the
# ship <-> review loop from a completed verdict with the round limit.
set -u

# shellcheck source=tests/lib.sh
# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

BRIEF="$ROOT/bin/fm-brief.sh"
ROUND="$ROOT/bin/fm-review-round.sh"
TMP_ROOT=$(fm_test_tmproot fm-review-round)

make_home() {  # <name>
  local home="$TMP_ROOT/$1"
  mkdir -p "$home/state" "$home/data" "$home/config"
  printf '%s\n' "$home"
}

# fm-review-round drives fm-send through "$FM_ROOT/bin/fm-send.sh", so the
# steering leg is stubbed in a copied bin tree; everything else runs from ROOT.
STUB_ROOT="$TMP_ROOT/stub-root"
mkdir -p "$STUB_ROOT"
cp -R "$ROOT/bin" "$STUB_ROOT/bin"
cat > "$STUB_ROOT/bin/fm-send.sh" <<'SH'
#!/usr/bin/env bash
# Test stub: record the send and succeed.
printf '%s\n' "$*" >> "${FM_TEST_ROUND_SEND_LOG:?FM_TEST_ROUND_SEND_LOG must name the send log}"
exit 0
SH
chmod +x "$STUB_ROOT/bin/fm-send.sh"

test_review_brief_requires_the_shipped_branch() {
  local home err
  home=$(make_home brief)
  err="$TMP_ROOT/brief-refusal.err"
  FM_HOME="$home" bash "$BRIEF" rev-brief1 some-proj --review 2>"$err" && {
    fail "a review brief without --base-branch must be refused"
  }
  assert_contains "$(cat "$err")" \
    "a review brief requires --base-branch" \
    "the refusal names the shipped branch as the review's subject"
  pass "a review brief requires --base-branch <ship-branch>"
}

test_review_brief_scaffolds_the_verdict_contract() {
  local home out brief_file
  home=$(make_home brief)
  out=$(FM_HOME="$home" bash "$BRIEF" rev-brief1 some-proj --review --base-branch fm/ship-brief1) \
    || fail "a review brief with --base-branch scaffolds"
  assert_contains "$out" "review; replace {TASK}" \
    "the scaffold names the review kind"
  brief_file="$home/data/rev-brief1/brief.md"
  assert_contains "$(cat "$brief_file")" "Base branch: fm/ship-brief1" \
    "the review brief records the shipped branch"
  assert_contains "$(cat "$brief_file")" \
    "This is a REVIEW task: the deliverable is a written verdict on work another crewmate already shipped, not a PR and not fixes." \
    "the review contract line is exact (fm-dispatch-resolve keys on it)"
  assert_contains "$(cat "$brief_file")" "Verdict: verified" \
    "the brief names the closed verdict set"
  assert_contains "$(cat "$brief_file")" "never commit" \
    "the review contract forbids commits"
  assert_contains "$(cat "$brief_file")" "human reviewers and automation" \
    "the verdict covers human and automation comments"
  assert_contains "$(cat "$brief_file")" "Pending automation" \
    "the brief owns the pending-automation wait instead of racing a lagging bot"
  assert_contains "$(cat "$brief_file")" "do NOT write a verdict" \
    "a timed-out automation wait blocks sign-off instead of approving"
  pass "the review brief scaffolds the verdict contract"
}

test_review_brief_refuses_delivery_flags() {
  local home err
  home=$(make_home brief)
  err="$TMP_ROOT/brief-mode.err"
  FM_HOME="$home" bash "$BRIEF" rev-brief2 some-proj --review --base-branch fm/ship-brief1 \
    --mode direct-PR 2>"$err" && {
    fail "a review brief must refuse --mode"
  }
  assert_contains "$(cat "$err")" "applies only to ship briefs" \
    "the --mode refusal keeps its boundary"
  pass "a review brief refuses the delivery flags"
}

test_review_spawn_contract_refusals() {
  local home err
  home=$(make_home spawn)
  err="$TMP_ROOT/spawn-refusal.err"
  FM_HOME="$home" FM_STATE_OVERRIDE="$home/state" FM_CONFIG_OVERRIDE="$home/config" \
    FM_DATA_OVERRIDE="$home/data" \
    bash "$ROOT/bin/fm-spawn.sh" rev-spawn1 some-proj --review 2>"$err" && {
    fail "a review spawn without --base-branch must be refused"
  }
  assert_contains "$(cat "$err")" \
    "a review spawn requires --base-branch" \
    "the spawn refusal matches the brief contract"
  err="$TMP_ROOT/spawn-of.err"
  FM_HOME="$home" FM_STATE_OVERRIDE="$home/state" FM_CONFIG_OVERRIDE="$home/config" \
    FM_DATA_OVERRIDE="$home/data" \
    bash "$ROOT/bin/fm-spawn.sh" rev-spawn1 some-proj --scout --review-of ship-spawn1 \
    2>"$err" && {
    fail "--review-of on a non-review spawn must be refused"
  }
  assert_contains "$(cat "$err")" "--review-of applies only to a --review spawn" \
    "the review-of flag is review-only"
  pass "the review spawn refuses a missing base and a misused review-of"
}

test_round_not_finished_and_off_contract() {
  local home rc err
  home=$(make_home loop)
  mkdir -p "$home/data/rev-loop1"
  printf 'kind=review\nreview_of=ship-loop1\n' > "$home/state/rev-loop1.meta"
  printf 'kind=ship\n' > "$home/state/ship-loop1.meta"
  err="$TMP_ROOT/round-noreport.err"
  FM_HOME="$home" bash "$ROUND" rev-loop1 2>"$err"; rc=$?
  expect_code 2 "$rc" "no report is not finished, not a verdict"
  assert_contains "$(cat "$err")" "has no report yet" \
    "the not-finished refusal names the report path"
  printf 'Verdict: something-else\n' > "$home/data/rev-loop1/report.md"
  FM_HOME="$home" bash "$ROUND" rev-loop1 2>"$err"; rc=$?
  expect_code 2 "$rc" "an off-contract verdict line is refused"
  assert_contains "$(cat "$err")" "does not open with 'Verdict:" \
    "the refusal names the verdict contract"
  pass "an unfinished or off-contract review is refused, not acted on"
}

test_round_verified_signs_off() {
  local home out
  home=$(make_home loop)
  mkdir -p "$home/data/rev-loop1"
  printf 'kind=review\nreview_of=ship-loop1\n' > "$home/state/rev-loop1.meta"
  printf 'kind=ship\n' > "$home/state/ship-loop1.meta"
  printf 'Verdict: verified\nLooks right.\n' > "$home/data/rev-loop1/report.md"
  out=$(FM_HOME="$home" bash "$ROUND" rev-loop1) || fail "verified verdict processes"
  assert_contains "$out" "verified: review rev-loop1 signs off ship task ship-loop1's work." \
    "the verified verdict names the sign-off"
  assert_contains "$out" "bin/fm-teardown.sh rev-loop1" \
    "the verified path tears the review down"
  pass "a verified verdict signs the ship task off and tears the review down"
}

test_round_changes_requested_steers_and_counts() {
  local home out send_log
  home=$(make_home loop)
  mkdir -p "$home/data/rev-loop1"
  printf 'kind=review\nreview_of=ship-loop1\n' > "$home/state/rev-loop1.meta"
  printf 'kind=ship\n' > "$home/state/ship-loop1.meta"
  printf 'Verdict: changes-requested\nhigh: src/a.go:10: bug\n' > "$home/data/rev-loop1/report.md"
  send_log="$TMP_ROOT/send.log"
  FM_TEST_ROUND_SEND_LOG="$send_log"
  export FM_TEST_ROUND_SEND_LOG
  rm -f "$send_log"
  out=$(FM_ROOT_OVERRIDE="$STUB_ROOT" FM_HOME="$home" bash "$STUB_ROOT/bin/fm-review-round.sh" rev-loop1) \
    || fail "changes-requested steers the ship task"
  assert_contains "$out" "round 1: steered ship task ship-loop1" \
    "the steering names the round and the ship task"
  assert_contains "$out" "review_round=1" \
    "the round is recorded on the ship task's meta"
  assert_contains "$out" "--review-of ship-loop1" \
    "the next-round instructions name the loop linkage"
  assert_contains "$(cat "$send_log")" "Review round 1 requested changes" \
    "the steer carries the round contract"
  assert_contains "$(cat "$send_log")" "high: src/a.go:10: bug" \
    "the steer carries the findings verbatim"
  assert_contains "$(cat "$home/state/ship-loop1.meta")" "review_round=1" \
    "the ship task's meta records the round"

  printf 'Verdict: changes-requested\nhigh: src/b.go:4: still broken\n' > "$home/data/rev-loop1/report.md"
  out=$(FM_ROOT_OVERRIDE="$STUB_ROOT" FM_HOME="$home" bash "$STUB_ROOT/bin/fm-review-round.sh" rev-loop1) \
    || fail "the second round steers again"
  assert_contains "$out" "round 2: steered ship task ship-loop1" \
    "the round count increments per changes-requested verdict"
  assert_equals "2" "$(grep '^review_round=' "$home/state/ship-loop1.meta" | tail -1 | cut -d= -f2-)" \
    "the meta carries the incremented round"
  pass "changes-requested steers the ship worker and counts the round"
}

test_round_limit_escalates() {
  local home rc err
  home=$(make_home loop)
  mkdir -p "$home/data/rev-loop1"
  printf 'kind=review\nreview_of=ship-loop1\n' > "$home/state/rev-loop1.meta"
  printf 'kind=ship\nreview_round=2\n' > "$home/state/ship-loop1.meta"
  printf 'Verdict: changes-requested\nhigh: src/c.go:1: third strike\n' > "$home/data/rev-loop1/report.md"
  err="$TMP_ROOT/round-limit.err"
  FM_HOME="$home" bash "$ROUND" rev-loop1 --max 2 2>"$err"; rc=$?
  expect_code 3 "$rc" "rounds exhausted escalates instead of steering again"
  assert_contains "$(cat "$err")" "escalation owed" \
    "the escalation names itself"
  assert_contains "$(cat "$err")" "review-max-rounds" \
    "the escalation names the limit knob"
  assert_equals "2" "$(grep '^review_round=' "$home/state/ship-loop1.meta" | tail -1 | cut -d= -f2-)" \
    "an escalated round is NOT recorded on the ship task"

  home=$(make_home limit)
  mkdir -p "$home/data/rev-lim1"
  printf 'kind=review\nreview_of=ship-lim1\n' > "$home/state/rev-lim1.meta"
  printf 'kind=ship\nreview_round=3\n' > "$home/state/ship-lim1.meta"
  printf 'Verdict: changes-requested\nhigh: src/a.go:1: bug\n' > "$home/data/rev-lim1/report.md"
  FM_HOME="$home" bash "$ROUND" rev-lim1 2>"$err"; rc=$?
  expect_code 3 "$rc" "the unconfigured limit is 3 rounds"
  assert_contains "$(cat "$err")" "has spent its 3 review fix round(s)" \
    "the escalation states the spent rounds"
  pass "the round limit stops the loop with the captain escalation"
}

test_round_refuses_wrong_kinds() {
  local home rc err
  home=$(make_home guard)
  printf 'kind=scout\nreview_of=ship-guard1\n' > "$home/state/rev-guard1.meta"
  err="$TMP_ROOT/round-kind.err"
  FM_HOME="$home" bash "$ROUND" rev-guard1 2>"$err"; rc=$?
  expect_code 1 "$rc" "a non-review task is refused"
  assert_contains "$(cat "$err")" "not a review task" \
    "the refusal names the kind guard"
  printf 'kind=review\n' > "$home/state/rev-guard2.meta"
  FM_HOME="$home" bash "$ROUND" rev-guard2 2>"$err"; rc=$?
  expect_code 1 "$rc" "a review without review_of is refused"
  assert_contains "$(cat "$err")" "no review_of" \
    "the refusal names the missing loop subject"
  pass "the loop driver refuses tasks that are not linked reviews"
}

test_review_brief_requires_the_shipped_branch
test_review_brief_scaffolds_the_verdict_contract
test_review_brief_refuses_delivery_flags
test_review_spawn_contract_refusals
test_round_not_finished_and_off_contract
test_round_verified_signs_off
test_round_changes_requested_steers_and_counts
test_round_limit_escalates
test_round_refuses_wrong_kinds

echo '# all fm-review-round tests passed'
