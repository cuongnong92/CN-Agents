#!/bin/bash
# Structural checks for the orchestrator-orca skill. bash 3.2 / BSD tools compatible.
# Usage: bash tests/orchestrator-orca/check.sh [--only <id>[,<id>...]] [skill_dir]
# Check ids are the function names without the check_ prefix.

REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ONLY=""
ONLY_SET=0
ONLY_MISSING=0
SKILL_DIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --only) if [ $# -lt 2 ]; then ONLY_MISSING=1; shift; else ONLY="$2"; ONLY_SET=1; shift 2; fi ;;
    --only=*) ONLY="${1#--only=}"; ONLY_SET=1; shift ;;
    *) SKILL_DIR="$1"; shift ;;
  esac
done
[ -n "$SKILL_DIR" ] || SKILL_DIR="$REPO_ROOT/skills/orchestrator-orca"
SKILL_MD="$SKILL_DIR/SKILL.md"

FAILS=0
fail() { echo "FAIL $1: $2"; FAILS=$((FAILS + 1)); }

# Every skill file that exists: SKILL.md plus references/*.md
skill_files() {
  [ -f "$SKILL_MD" ] && echo "$SKILL_MD"
  for f in "$SKILL_DIR"/references/*.md; do
    [ -f "$f" ] && echo "$f"
  done
  return 0
}

check_exists() {
  [ -f "$SKILL_MD" ] || fail exists "$SKILL_MD not found"
}

check_frontmatter() {
  [ -f "$SKILL_MD" ] || { fail frontmatter "SKILL.md missing"; return; }
  local fm
  fm=$(perl -ne 'if($.==1){exit 1 unless /^---\s*$/; next} last if /^---\s*$/; print' "$SKILL_MD") \
    || { fail frontmatter "no YAML frontmatter"; return; }
  echo "$fm" | grep -q '^name: orchestrator-orca[[:space:]]*$' || fail frontmatter "name: orchestrator-orca missing"
  local desc
  desc=$(echo "$fm" | perl -e '
    my $in=0; my @p;
    while(<STDIN>){
      chomp;
      if(!$in && /^description:\s*(.*)$/){ my $v=$1; $in=1; push @p,$v unless $v =~ /^[>|][+-]?$/; next }
      if($in){ last unless /^\s+\S/ || /^\s*$/; s/^\s+//; push @p,$_ if length }
    }
    my $s=join(" ",@p); $s =~ s/^["\x27]//; $s =~ s/["\x27]$//; print $s;')
  [ -n "$desc" ] || { fail frontmatter "description missing"; return; }
  case "$desc" in "Use when"*) ;; *) fail frontmatter "description must start with 'Use when'" ;; esac
  case "$desc" in *orchestrator-orca*) ;; *) fail frontmatter "description must name orchestrator-orca" ;; esac
  [ "${#desc}" -le 1024 ] || fail frontmatter "description is ${#desc} chars (max 1024)"
}

check_links() {
  [ -f "$SKILL_MD" ] || { fail links "SKILL.md missing"; return; }
  local linked ref f
  linked=$(grep -o 'references/[A-Za-z0-9_.-]*\.md' "$SKILL_MD" | sort -u)
  for ref in $linked; do
    [ -f "$SKILL_DIR/$ref" ] || fail links "SKILL.md links $ref but it does not exist"
  done
  for f in "$SKILL_DIR"/references/*.md; do
    [ -f "$f" ] || continue
    ref="references/$(basename "$f")"
    echo "$linked" | grep -qx "$ref" || fail links "$ref is not linked from SKILL.md"
  done
}

check_budget() {
  local f n max
  while IFS= read -r f; do
    case "$f" in */SKILL.md) max=1300 ;; *) max=1200 ;; esac
    n=$(wc -w < "$f" | tr -d ' ')
    [ "$n" -le "$max" ] || fail budget "$(basename "$f") has $n words (max $max)"
  done < <(skill_files)
}

check_english() {
  local f
  while IFS= read -r f; do
    perl -CSD -Mutf8 -ne 'exit 1 if /[ăâđêôơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]/i' "$f" \
      || fail english "$(basename "$f") contains Vietnamese diacritics"
  done < <(skill_files)
}

check_no_heredoc() {
  local f
  while IFS= read -r f; do
    perl -ne '$in=!$in if /^\s*```/; if($in && /<</){print "$.\n"; $bad=1} END{exit $bad?1:0}' "$f" >/dev/null \
      || fail no_heredoc "$(basename "$f") has << inside a fenced code block"
  done < <(skill_files)
}

check_gate() {
  [ -f "$SKILL_MD" ] || { fail gate "SKILL.md missing"; return; }
  local kw
  for kw in push merge deploy publish force-push credentials immediately; do
    grep -qi -- "$kw" "$SKILL_MD" || fail gate "SKILL.md missing gate keyword '$kw'"
  done
}

check_orca_live() {
  [ -f "$SKILL_MD" ] || { fail orca_live "SKILL.md missing"; return; }
  grep -qF 'skills get orchestration' "$SKILL_MD" || fail orca_live "SKILL.md must contain 'skills get orchestration'"
  grep -qF 'Add `--model` only if the user named one' "$SKILL_MD" \
    && fail orca_live "SKILL.md quotes the Orca guide's --model line; paraphrase the override"
  return 0
}

check_routing() {
  local f="$SKILL_DIR/references/model-routing.md" t
  [ -f "$f" ] || { fail routing "model-routing.md missing"; return; }
  for t in '## Roster' 'roster.json' 'agent installed --json' 'agent default' '## Vendor choice' \
           '--model' '--effort' 'one tier up' 'Outside agent' 'outside review: skipped' 'Never from memory'            'Only `medium` and `high`' 'always `medium`, never raised' 'Cross-model reviewer, every wave'; do
    grep -qF -- "$t" "$f" || fail routing "model-routing.md missing '$t'"
  done
}

check_portable() {
  local f
  # No vendor model ids outside the illustrative example line of model-routing.md.
  while IFS= read -r f; do
    perl -ne 'next if /^Example \(/; if(/\b(claude-(fable|opus|sonnet|haiku)-\d|gpt-\d)/){$bad=1} END{exit $bad?1:0}' "$f" \
      || fail portable "$(basename "$f") hard-codes a model id"
    grep -qi 'vietnamese' "$f" && fail portable "$(basename "$f") names a fixed user language"
    perl -ne '$in=!$in if /^\s*```/; if($in && /\|\| *echo/){$bad=1} END{exit $bad?1:0}' "$f" \
      || fail portable "$(basename "$f") has a POSIX-only one-liner in a code block"
  done < <(skill_files)
  grep -qF "user's language" "$SKILL_MD" || fail portable "SKILL.md missing the user's-language rule"
  grep -qF 'user_language' "$SKILL_DIR/references/run-records.md" || fail portable "run-records.md missing user_language"
  grep -qF '~/.orchestrator-orca/runs/' "$SKILL_DIR/references/run-records.md" || fail portable "run-records.md missing the agent-neutral run dir"
  grep -qF '~/.claude/orchestrator-orca/runs/' "$SKILL_DIR/references/run-records.md" || fail portable "run-records.md must still scan the legacy run dir"
  grep -qF 'mattpocock/skills' "$SKILL_DIR/references/research-and-clarify.md" || fail portable "research-and-clarify.md missing the skill source"
  grep -qF 'Skill missing in your session' "$SKILL_DIR/references/research-and-clarify.md" || fail portable "research-and-clarify.md missing the inline fallback"
}

check_contracts() {
  local f="$SKILL_DIR/references/worker-contracts.md" h s n
  [ -f "$f" ] || { fail contracts "worker-contracts.md missing"; return; }
  for h in "## Lead brief" "## Specialist brief" "## Reviewer brief" "## ChatGPT delegate brief" \
           "## Advisor-fallback brief" "## worker_done report" "## Validating a report"; do
    grep -qxF -- "$h" "$f" || fail contracts "worker-contracts.md missing heading '$h'"
  done
  for s in "Unverified" "Result" "Failed or skipped" "Also changed" "head SHA" \
           "never weaken, skip or delete a test" "Your human partner" "coordinator"; do
    grep -qF -- "$s" "$f" || fail contracts "worker-contracts.md missing '$s'"
  done
  n=$(grep -cF 'Do not run brainstorming' "$f")
  [ "$n" -ge 2 ] || fail contracts "'Do not run brainstorming' must appear in specialist and reviewer briefs (found $n)"
  grep -qF 'visual companion is already declined' "$f" || fail contracts "Lead brief must decline brainstorming's visual companion"
  grep -qF "visual companion is always declined" "$SKILL_DIR/references/coordinator-checks.md" || fail contracts "coordinator-checks.md must decline brainstorming's visual companion"
}

check_research() {
  local f="$SKILL_DIR/references/research-and-clarify.md" t
  [ -f "$f" ] || { fail research "research-and-clarify.md missing"; return; }
  for t in grilling domain-modeling grill-with-docs ask-chatgpt '--target web' WebSearch \
           'ChatGPT not consulted' 'docs-drafts/' 'clarified-brief.md' 'one driver'; do
    grep -qiF -- "$t" "$f" || fail research "research-and-clarify.md missing '$t'"
  done
}

check_review() {
  local f="$SKILL_DIR/references/review-and-parallel.md" t
  [ -f "$f" ] || { fail review "review-and-parallel.md missing"; return; }
  for t in '1 wave' UNAVAILABLE 'contract misread' 'valid-actionable' 'valid trade-off' noise \
           'new-child' 'integration diff' 'same failure repeated twice' '## Layer 0: spec and plan approval'; do
    grep -qF -- "$t" "$f" || fail review "review-and-parallel.md missing '$t'"
  done
}

check_records() {
  local f="$SKILL_DIR/references/run-records.md" t
  [ -f "$f" ] || { fail records "run-records.md missing"; return; }
  for t in '"dispatch_id"' '"head_sha"' '"pending_gates"' 'never re-dispatch'; do
    grep -qF -- "$t" "$f" || fail records "run-records.md missing '$t'"
  done
}

check_skill_body() {
  [ -f "$SKILL_MD" ] || { fail skill_body "SKILL.md missing"; return; }
  local t
  for t in trivial small standard large Mechanical Taste Hard Gate advisor Portability \
           new-child state.json decisions.md 'Advisor-fallback brief' 'ChatGPT delegate brief' 'Dispatch IDs'; do
    grep -qF -- "$t" "$SKILL_MD" || fail skill_body "SKILL.md missing '$t'"
  done
}

check_readme_effort() {
  local f="$REPO_ROOT/README.md" p
  [ -f "$f" ] || { fail readme_effort "README.md missing at $f"; return; }
  for p in 'only ever picks `medium` or `high`' 'Frontier models always run at `medium`'; do
    grep -qF -- "$p" "$f" || fail readme_effort "README.md missing '$p'"
  done
}

check_coordinator() {
  local f="$SKILL_DIR/references/coordinator-checks.md" h t
  [ -f "$f" ] || { fail coordinator "coordinator-checks.md missing"; return; }
  for h in "## On wake" "## Launch check" "## Validating a report" "## Layer 0: spec and plan approval" \
           "## Advisor caps" "## Coordinator-stopped fallback"; do
    grep -qxF -- "$h" "$f" || fail coordinator "coordinator-checks.md missing heading '$h'"
  done
  for t in 'input_accepted' 'terminal send --terminal <handle> --enter' 'restart once on the same tier' \
           'status --porcelain' "re-run the brief's \`Verify with:\`" 'names who ran the command' \
           'claim, not evidence' 'At most 2 fix rounds' 'the run'\''s one cross-review is layer 3' 'at most once each' 'only for a Critical finding' 'not to a later spec change' 'override the Hard rule' \
           'finding -> verdict' 'one-line reason per Critical or Important one' 'consult the advisor in this turn' \
           'Done when the reply is sent and `phase` is back to `dispatch`' 'This ruling overrides any decision' 'must re-ask at its new head' \
           'one sanctioned exception'; do
    grep -qF -- "$t" "$f" || fail coordinator "coordinator-checks.md missing '$t'"
  done
}

check_audit_rules() {
  local t f
  [ -f "$SKILL_MD" ] || { fail audit_rules "SKILL.md missing"; return; }
  for t in '## Log' 'Get-Date -Format o' 'never estimated or rounded' 'never a heredoc' \
           'Consult the advisor in the same turn' 'earlier or conditional advice is not a consult' 'advisor optional, at most once each' \
           'changing an approved spec or frozen contract' 'names who ran it' '## Launch check'; do
    grep -qF -- "$t" "$SKILL_MD" || fail audit_rules "SKILL.md missing '$t'"
  done
  f="$SKILL_DIR/references/worker-contracts.md"
  for t in 'then the plan before SDD' 'only next to the approval message id' 'coordinator stopped or is unavailable' \
           'park contract, spec, gate and Hard items' 'into every implementer prompt' 'caches (.venv, .pytest_cache, indexes)' \
           "outside this run's own unpushed"; do
    grep -qF -- "$t" "$f" || fail audit_rules "worker-contracts.md missing '$t'"
  done
  f="$SKILL_DIR/references/research-and-clarify.md"
  for t in '{{run_dir}}/frontier.md' 'returns cited URLs' 'Log the route each question took'; do
    grep -qF -- "$t" "$f" || fail audit_rules "research-and-clarify.md missing '$t'"
  done
  f="$SKILL_DIR/references/review-and-parallel.md"
  for t in 'started but no activity' 'Chained overlap' '`fixed_by` N+1' 'No fresh reviewer: one cross-model review per branch'; do
    grep -qF -- "$t" "$f" || fail audit_rules "review-and-parallel.md missing '$t'"
  done
  f="$SKILL_DIR/references/run-records.md"
  for t in '"fixed_by"' 'lets you skip it' 'each approval reply' 'from the shell clock at write time' 'never with a heredoc'; do
    grep -qF -- "$t" "$f" || fail audit_rules "run-records.md missing '$t'"
  done
}

check_reopen() {
  local f t
  f="$SKILL_DIR/references/model-routing.md"
  [ -f "$f" ] || { fail reopen "model-routing.md missing"; return; }
  for t in 'Reopen first' 'send --to dispatch:<old dispatch_id>' 'then the original brief path'            'record its new `dispatch_id` and `task_id`' 'receipt shows a fresh agent without the worktree'            "the worker's own draft to check, not settled work" 'no send, no second agent'; do
    grep -qF -- "$t" "$f" || fail reopen "model-routing.md missing '$t'"
  done
  f="$SKILL_DIR/references/run-records.md"
  [ -f "$f" ] || { fail reopen "run-records.md missing"; return; }
  for t in 'reopen it in place first' 'A pause is a message, not a process freeze' 'still lost if Orca restarts'            'no `send`, no second agent' 'states whether the pause still holds'; do
    grep -qF -- "$t" "$f" || fail reopen "run-records.md missing '$t'"
  done
}

# Later tasks append functions above and ids here.
CHECKS=(exists frontmatter links budget english no_heredoc gate orca_live routing portable contracts research review records skill_body readme_effort coordinator audit_rules reopen)

RUN=("${CHECKS[@]}")
if [ "$ONLY_MISSING" = 1 ] || { [ "$ONLY_SET" = 1 ] && [ -z "$ONLY" ]; }; then
  RUN=()
  fail only "missing check list"
elif [ "$ONLY_SET" = 1 ]; then
  RUN=()
  OLDIFS="$IFS"; IFS=','
  for id in $ONLY; do
    known=0
    for c in "${CHECKS[@]}"; do [ "$c" = "$id" ] && known=1; done
    if [ "$known" = 1 ]; then RUN+=("$id"); else fail only "unknown check $id"; fi
  done
  IFS="$OLDIFS"
fi

for id in ${RUN[@]+"${RUN[@]}"}; do "check_$id"; done

if [ "$FAILS" -eq 0 ]; then echo OK; exit 0; fi
echo "$FAILS failures"; exit 1
