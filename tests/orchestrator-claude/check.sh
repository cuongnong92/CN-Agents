#!/bin/bash
# Structural checks for the orchestrator-claude skill. bash 3.2 / BSD tools compatible.
# Usage: bash tests/orchestrator-claude/check.sh [--only <id>[,<id>...]] [skill_dir]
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
[ -n "$SKILL_DIR" ] || SKILL_DIR="$REPO_ROOT/skills/orchestrator-claude"
SKILL_MD="$SKILL_DIR/SKILL.md"
README_ROOT="${README_ROOT:-$REPO_ROOT}"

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

# Fail closed: a skill dir with no skill files must not pass a check that only iterates skill_files.
require_skill_files() {
  [ -n "$(skill_files)" ] || { fail "$1" "no skill files in $SKILL_DIR"; return 1; }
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
  echo "$fm" | grep -q '^name: orchestrator-claude[[:space:]]*$' || fail frontmatter "name: orchestrator-claude missing"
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
  case "$desc" in *orchestrator-claude*) ;; *) fail frontmatter "description must name orchestrator-claude" ;; esac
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
  require_skill_files budget || return
  while IFS= read -r f; do
    case "$f" in */SKILL.md) max=1300 ;; *) max=1200 ;; esac
    n=$(wc -w < "$f" | tr -d ' ')
    [ "$n" -le "$max" ] || fail budget "$(basename "$f") has $n words (max $max)"
  done < <(skill_files)
}

check_english() {
  local f
  require_skill_files english || return
  while IFS= read -r f; do
    perl -CSD -Mutf8 -ne 'exit 1 if /[ăâđêôơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]/i' "$f" \
      || fail english "$(basename "$f") contains Vietnamese diacritics"
  done < <(skill_files)
}

check_no_heredoc() {
  local f
  require_skill_files no_heredoc || return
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
  grep -qF -- 'install.sh' "$SKILL_MD" || fail gate "SKILL.md missing 'install.sh'"
}

# Approved prohibition sentences (exact, one line each). The only places the guarded terms may appear.
S_BYPASS='Never pass --dangerously-skip-permissions, bypassPermissions, --dangerously-bypass-approvals-and-sandbox, danger-full-access or --approve-for-me.'
S_WORKFLOW="Never use the Workflow tool: it needs the user's explicit opt-in."

check_routing() {
  local f="$SKILL_DIR/references/model-routing.md" t
  [ -f "$f" ] || { fail routing "model-routing.md missing"; return; }
  for t in '## Roster' 'roster.json' '<run dir>/roster.json' 'read-only to the coordinator' 'agent default' \
           '## Vendor choice' 'one tier up' 'Outside agent' 'reduced coverage: same-vendor review' 'Never from memory' \
           'Only `medium` and `high`' 'always `medium`, never raised' 'Cross-model reviewer, every wave' 'model: inherit (no roster tiers)' \
           'never on the Codex frontier tier' 'codex frontier tier: not used' \
           '| Cross-model reviewer, every wave | smart | high |' \
           '"excluded"' "Every \`codex exec\` passes its tier's permitted (not \`excluded\`) \`-m\` id, else the nearest permitted tier's, never omitted" \
           '`reduced coverage: same-vendor review (no permitted codex model)`' '(`Agent` workers only)' \
           'A lost worker whose exit is confirmed is resumed in place first; a new worktree only when that resume is impossible.'; do
    grep -qF -- "$t" "$f" || fail routing "model-routing.md missing '$t'"
  done
}

check_portable() {
  local f
  require_skill_files portable || return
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
  grep -qF '~/.orchestrator-claude/runs/' "$SKILL_DIR/references/run-records.md" || fail portable "run-records.md missing the agent-neutral run dir"
  grep -qF 'mattpocock/skills' "$SKILL_DIR/references/research-and-clarify.md" || fail portable "research-and-clarify.md missing the skill source"
  grep -qF 'Skill missing in your session' "$SKILL_DIR/references/research-and-clarify.md" || fail portable "research-and-clarify.md missing the inline fallback"
}

check_contracts() {
  local f="$SKILL_DIR/references/worker-contracts.md" h s n
  [ -f "$f" ] || { fail contracts "worker-contracts.md missing"; return; }
  for h in "## Lead brief" "## Specialist brief" "## Reviewer brief" "## ChatGPT delegate brief" \
           "## Advisor-fallback brief" "## ASK block" "## DONE report"; do
    grep -qxF -- "$h" "$f" || fail contracts "worker-contracts.md missing heading '$h'"
  done
  for s in "Unverified" "Result" "Failed or skipped" "Also changed" "head SHA" "Worktree" \
           "never weaken, skip or delete a test" "Your human partner" "coordinator" \
           'git commit --allow-empty' "is not the user's checkout" 'Fail closed' \
           'reply-only workers (no worktree) keep it in the ASK' \
           'and write no file. Spec and plan approvals' \
           "Attempt: {{attempt}} (or a later message's)" \
           'Attempt (as in ASK); Status' \
           '`{{attempt}}` (current `attempt`, refilled per new brief; others 1)'; do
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
           'integration diff' 'same failure repeated twice' '## Layer 0: spec and plan approval' '"deps"' 'isolation: "worktree"' \
           'git merge-base --is-ancestor' 'newest started link' 'never `--force`' 'do not block it' \
           'a refused (dirty) one is kept and reported'; do
    grep -qF -- "$t" "$f" || fail review "review-and-parallel.md missing '$t'"
  done
}

check_records() {
  local f="$SKILL_DIR/references/run-records.md" t
  [ -f "$f" ] || { fail records "run-records.md missing"; return; }
  for t in '"handle"' '"mechanism"' '"head_sha"' '"pending_gates"' '"deps"' 'never re-dispatch' \
           'liveness unverifiable' 'confirmed exit' '<run dir>/roster.json' \
           'never reuse one' '"common_dir"' '"sha"' 'a mid-run answer keeps `phase`' 'user-owned actions' \
           'never `--force`' 'A refused (dirty) worktree is kept' 'Ignored run files' \
           '`repo` and `common_dir` equal this checkout' 'a report counts only if it is that attempt' \
           'even when `head_sha` is set' 'reconcile it passively' \
           'only after the terminal review closed and every worker' '`phase` becomes `done` only after the final report' \
           'Reconcile liveness first' 'never accept its report' 'then decide its `of`' 'reviews: a fresh one' \
           'for every unsettled workstream and review (a `done` workstream whose worktree cleanup removed: only `git rev-parse <branch>` matching `head_sha`; a closed review: nothing)' \
           'A pause is a message, not a process freeze: a lost paused worker is resumed in place once the user lifts the pause, and the resume message states whether the pause still holds.' \
           '"attempt": 1, "pause": null' \
           '`attempt`: 1 at launch, +1 per relaunch or message opening a worker turn.' \
           "\`ref\` (the user's message, quoted, or its \`decisions.md\` time)" \
           '`pause` set: idle (no message, restart or new worker) until the user lifts it; tell them.' \
           'pause set or lifted' \
           'A saved ASK (`asking`): answer it (`## On wake`), never as a lost worker' \
           '(`Attempt`, branch and worktree match `state.json`)' \
           "an earlier session's agent id: Restart in a new worktree with the ASK, its answer and the Restart facts." \
           '`git -C <worktree> --no-optional-locks status --porcelain`'; do
    grep -qF -- "$t" "$f" || fail records "run-records.md missing '$t'"
  done
  # Finding 1's original defect must not come back: cleanup or phase done on a gate answer.
  for t in 'Once the gate is answered, remove' 'set `phase` to `done` when none remain'; do
    grep -qF -- "$t" "$f" && fail records "run-records.md contains forbidden '$t'"
  done
  return 0
}

check_skill_body() {
  [ -f "$SKILL_MD" ] || { fail skill_body "SKILL.md missing"; return; }
  local t
  for t in trivial small standard large Mechanical Taste Hard Gate advisor Portability \
           state.json decisions.md 'Advisor-fallback brief' 'ChatGPT delegate brief' \
           'references/native-mechanics.md' 'never acts as a coordinator' 'isolation: "worktree"'; do
    grep -qF -- "$t" "$SKILL_MD" || fail skill_body "SKILL.md missing '$t'"
  done
}

check_readme_effort() {
  local f="$README_ROOT/README.md" p
  [ -f "$SKILL_MD" ] || fail readme_effort "SKILL.md missing in $SKILL_DIR: no skill to document"
  [ -f "$f" ] || { fail readme_effort "README.md missing at $f"; return; }
  for p in 'only ever picks `medium` or `high`' 'Frontier models always run at `medium`'; do
    grep -qF -- "$p" "$f" || fail readme_effort "README.md missing '$p'"
  done
}

check_coordinator() {
  local f="$SKILL_DIR/references/coordinator-checks.md" h t
  [ -f "$f" ] || { fail coordinator "coordinator-checks.md missing"; return; }
  for h in "## On wake" "## Launch check" "## Validating a report" "## Layer 0: spec and plan approval" \
           "## Advisor caps" "## Stopped without reporting"; do
    grep -qxF -- "$h" "$f" || fail coordinator "coordinator-checks.md missing heading '$h'"
  done
  for t in 'restart once on the same tier' 'status --porcelain' "re-run the brief's \`Verify with:\`" \
           'names who ran the command' 'claim, not evidence' 'At most 2 fix rounds' \
           'the run'\''s one cross-review is layer 3' 'at most once each' 'only for a Critical finding' \
           'not to a later spec change' 'override the Hard rule' 'finding -> verdict' \
           'one-line reason per Critical or Important one' 'consult the advisor in this turn' \
           'must re-ask at its new head' 'fresh reviewer' 'Reply-only workers: skip steps 3 and 6' \
           'Worktree gone: no follow-up; a fresh worker with its Restart brief' \
           'an ASK or DONE whose `Attempt` is not the current `attempt` is stale: log it, never accept it' \
           '`Attempt` is current' \
           'the re-entry line, the new `Attempt`' \
           '`git -C <worktree> log` and `--no-optional-locks status --porcelain`'; do
    grep -qF -- "$t" "$f" || fail coordinator "coordinator-checks.md missing '$t'"
  done
}

check_audit_rules() {
  local t f
  [ -f "$SKILL_MD" ] || { fail audit_rules "SKILL.md missing"; return; }
  for t in '## Log' 'Get-Date -Format o' 'never estimated or rounded' 'never a heredoc' \
           'Consult the advisor in the same turn' 'earlier or conditional advice is not a consult' \
           'advisor optional, at most once each' \
           'changing an approved spec or frozen contract' 'names who ran it' '## Launch check'; do
    grep -qF -- "$t" "$SKILL_MD" || fail audit_rules "SKILL.md missing '$t'"
  done
  f="$SKILL_DIR/references/worker-contracts.md"
  for t in 'then the plan before SDD' 'only next to the reply id' 'into every implementer prompt' \
           'caches (.venv, .pytest_cache, indexes)' "outside this run's own unpushed" \
           'finish and commit all unblocked work'; do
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

check_native() {
  local f="$SKILL_DIR/references/native-mechanics.md" t
  [ -f "$f" ] || { fail native "native-mechanics.md missing"; return; }
  for t in 'isolation: "worktree"' 'SendMessage' 'TaskStop' 'run_in_background' 'git rev-parse --show-toplevel' \
           'git rev-parse --git-common-dir' "is not the user's checkout" 'git switch -c' 'git commit --allow-empty' \
           'Fail closed' 'Before anything else: run `pwd`' 'default branch' 'codex exec -C' '-s workspace-write' \
           'thread.started' 'git switch --detach' 'reply only' '.claude/worktrees/' "$S_BYPASS" "$S_WORKFLOW" \
           'validate it without the worktree' 'record the pending Hard decision in `reviews`' \
           'Every `SendMessage` to a worker with a worktree' \
           'the reply id, the new `Attempt: <n>`' \
           'For a reply-only helper (no worktree; ASK inline per `references/worker-contracts.md`), omit the re-entry line.' \
           '`-m` (always a permitted id)'; do
    grep -qF -- "$t" "$f" || fail native "native-mechanics.md missing '$t'"
  done
}

check_zero_orca() {
  local f t
  require_skill_files zero_orca || return 0
  while IFS= read -r f; do
    grep -qi -- 'orca' "$f" && fail zero_orca "$(basename "$f") mentions orca"
    for t in 'orchestration skill' 'orchestration worker-' 'orchestration send' 'orchestration ask' 'worker-start' \
             'dispatch_id' 'dispatch:' 'task-create' 'run-create' '--spec-file'; do
      grep -qF -- "$t" "$f" && fail zero_orca "$(basename "$f") contains forbidden '$t'"
    done
  done < <(skill_files)
  return 0
}

check_self_contained() {
  local f t
  require_skill_files self_contained || return 0
  while IFS= read -r f; do
    for t in 'skills/orchestrator-' '../' 'orchestrator-codex/references'; do
      grep -qF -- "$t" "$f" && fail self_contained "$(basename "$f") contains '$t'"
    done
  done < <(skill_files)
  return 0
}

# Remove the approved sentences from each file, then fail on any remaining guarded term.
check_safety() {
  local f="$SKILL_DIR/references/native-mechanics.md" t out
  [ -f "$f" ] || fail safety "native-mechanics.md missing"
  if [ -f "$f" ]; then
    grep -qF -- "$S_BYPASS" "$f" || fail safety "native-mechanics.md lacks the approved bypass sentence"
    grep -qF -- "$S_WORKFLOW" "$f" || fail safety "native-mechanics.md lacks the approved Workflow sentence"
  fi
  while IFS= read -r f; do
    out=$(S1="$S_BYPASS" S2="$S_WORKFLOW" TERMS='--dangerously-skip-permissions
bypassPermissions
--dangerously-bypass-approvals-and-sandbox
danger-full-access
--approve-for-me
worktree remove --force
Workflow' perl -0777 -ne '
        for my $s ($ENV{S1}, $ENV{S2}) { s/\Q$s\E//g }
        for my $w (split /\n/, $ENV{TERMS}) { print "$w\n" if index($_, $w) >= 0 }' "$f")
    while IFS= read -r t; do
      [ -n "$t" ] && fail safety "$(basename "$f") contains guarded term '$t' outside the approved sentences"
    done <<EOF_T
$out
EOF_T
  done < <(skill_files)
  return 0
}

check_readme() {
  local name f t m out line
  [ -f "$SKILL_MD" ] || fail readme "SKILL.md missing in $SKILL_DIR: no skill to document"
  for name in README.md README.vi.md README.zh-CN.md; do
    f="$README_ROOT/$name"
    [ -f "$f" ] || { fail readme "$name missing at $f"; continue; }
    out=$(MARKERS='<!-- orchestrator-claude:what -->
<!-- orchestrator-claude:setup -->
<!-- orchestrator-claude:quickstart -->
<!-- orchestrator-claude:fallback -->
<!-- orchestrator-claude:troubleshooting -->
<!-- orchestrator-codex:what -->
<!-- orchestrator-codex:setup -->
<!-- orchestrator-codex:quickstart -->
<!-- orchestrator-codex:fallback -->
<!-- orchestrator-codex:troubleshooting -->
<!-- orchestrators:which -->
<!-- risk:approval-prompts -->
<!-- risk:add-dir -->
<!-- risk:gate-timing -->
<!-- risk:writer-path-unverified -->
<!-- risk:runs-dir-writable -->
<!-- risk:not-run-live -->' perl -0777 -ne '
      my @l = split /\n/, $_, -1;
      for my $m (split /\n/, $ENV{MARKERS}) {
        my $found = 0; my $bad = 0;
        for (my $i = 0; $i < @l; $i++) {
          next if index($l[$i], $m) < 0;
          $found = 1;
          my $nxt;
          for (my $j = $i + 1; $j < @l; $j++) { next if $l[$j] =~ /^\s*$/; $nxt = $l[$j]; last }
          $bad = 1 if !defined($nxt) || $nxt =~ /^\s*<!--.*-->\s*$/;
        }
        print "missing\t$m\n" unless $found;
        print "unfollowed\t$m\n" if $found && $bad;
      }' "$f")
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      m="${line#*$'	'}"
      case "$line" in
        missing*) fail readme "$name missing marker '$m'" ;;
        *) fail readme "$name marker '$m' is not followed by text" ;;
      esac
    done <<EOF_M
$out
EOF_M
    for t in '/orchestrator-claude' '/orchestrator-codex' 'codex --add-dir ~/.orchestrator-codex/runs' \
             'reduced coverage: same-vendor review' 'model: inherit (no roster tiers)' 'request_user_input_async' \
             'orchestrator-codex has no advisor'; do
      grep -qF -- "$t" "$f" || fail readme "$name missing token '$t'"
    done
  done
  return 0
}

CHECKS=(exists frontmatter links budget english no_heredoc gate routing portable contracts research review records skill_body readme_effort coordinator audit_rules native zero_orca self_contained safety readme)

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
