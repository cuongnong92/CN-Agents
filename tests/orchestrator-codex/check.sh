#!/bin/bash
# Structural checks for the orchestrator-codex skill. bash 3.2 / BSD tools compatible.
# Usage: bash tests/orchestrator-codex/check.sh [--only <id>[,<id>...]] [skill_dir]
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
[ -n "$SKILL_DIR" ] || SKILL_DIR="$REPO_ROOT/skills/orchestrator-codex"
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
  echo "$fm" | grep -q '^name: orchestrator-codex[[:space:]]*$' || fail frontmatter "name: orchestrator-codex missing"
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
  case "$desc" in *orchestrator-codex*) ;; *) fail frontmatter "description must name orchestrator-codex" ;; esac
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
S_PREFIX="Never offer a prefix_rule: a reusable prefix would match any target or policy."

check_routing() {
  local f="$SKILL_DIR/references/model-routing.md" t
  [ -f "$f" ] || { fail routing "model-routing.md missing"; return; }
  for t in '## Roster' 'roster.json' '<run dir>/roster.json' 'read-only to the coordinator' 'agent default' \
           '## Vendor choice' 'one tier up' 'Outside agent' 'reduced coverage: same-vendor review' 'Never from memory' \
           'Only `medium` and `high`' 'Outside agent (`claude -p`): per the role table' 'Cross-model reviewer, every wave' 'model: inherit (no roster tiers)' \
           'never on the Codex frontier tier' 'codex frontier tier: not used (orchestrator-codex)' \
           'Codex workers: `medium`; Codex cheap tier: `high`' \
           '| Cross-model reviewer, every wave | claude | smart | high |' \
           '"excluded"' "passes its tier's permitted (not \`excluded\`) id, else the nearest permitted tier's, never omitted" \
           'Only `claude -p` omits its model' 'resolves its tier first' "passes its effective tier's level" \
           'a cheap `high` is a routing failure' 'then the step 8 report' \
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
  grep -qF '~/.orchestrator-codex/runs/' "$SKILL_DIR/references/run-records.md" || fail portable "run-records.md missing the agent-neutral run dir"
  grep -qF 'mattpocock/skills' "$SKILL_DIR/references/research-and-clarify.md" || fail portable "research-and-clarify.md missing the skill source"
  grep -qF 'Skill missing in your session' "$SKILL_DIR/references/research-and-clarify.md" || fail portable "research-and-clarify.md missing the inline fallback"
}

check_contracts() {
  local f="$SKILL_DIR/references/worker-contracts.md" h s n
  [ -f "$f" ] || { fail contracts "worker-contracts.md missing"; return; }
  for h in "## Lead brief" "## Specialist brief" "## Reviewer brief" "## ChatGPT delegate brief" \
           "## ASK block" "## DONE report"; do
    grep -qxF -- "$h" "$f" || fail contracts "worker-contracts.md missing heading '$h'"
  done
  for s in "Unverified" "Result" "Failed or skipped" "Also changed" "head SHA" "Worktree" \
           "never weaken, skip or delete a test" "Your human partner" "coordinator" \
           'Fail closed' '`git rev-parse --show-toplevel` is {{worktree}}' \
           '`git merge-base HEAD {{base_ref}}` equals `git rev-parse {{base_ref}}`' \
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
           'integration diff' 'same failure repeated twice' '## Layer 0: spec and plan approval' '"deps"' 'git worktree add' \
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
           'even when `head_sha` is set' 'reconcile passively' \
           'only after the terminal review closed and every worker' '`phase` becomes `done` only after the final report' \
           'Reconcile liveness first' 'never accept its report' 'in `state.json` before the first poll' 'reviews, check-runners and spawned workers: a fresh one' \
           'Record each launch (worker, worktree, command, exec session id)' 'Before the preflight launch' 'resumed session is a new Codex session' \
           'for every unsettled workstream, review and check-runner (a `done` workstream whose worktree cleanup removed: only `git rev-parse <branch>` matching `head_sha`; a closed review: nothing)' \
           'A pause is a message, not a process freeze: a lost paused worker is resumed in place once the user lifts the pause, and the resume message states whether the pause still holds.' \
           '"attempt": 1, "pause": null' \
           '`attempt`: 1 at launch, +1 per relaunch or message opening a worker turn.' \
           "\`ref\` (the user's message, quoted, or its \`decisions.md\` time)" \
           '`pause` set: idle (no message, restart or new worker) until the user lifts it; tell them.' \
           'pause set or lifted' \
           'A saved ASK (`asking`): answer it (`## On wake`), never as a lost worker' \
           '(`Attempt`, branch and worktree match `state.json`)' \
           '(status only with `--no-optional-locks`)' \
           '(escalated; justification `<name>: worktree remove <wt>`)' 'so is an earlier `<run>-preflight-*` one'; do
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
           state.json decisions.md 'ChatGPT delegate brief' \
           'references/native-mechanics.md' 'never acts as a coordinator' 'codex exec' \
           'Every run ends with this report, a blocked or early-stopped one included, and every report states: the writer path is unverified live; one approval prompt per escalated command is an accepted risk.' \
           'each a one-shot escalated approval with a `justification` naming the worker and path:' \
           'Record each launch (worker, worktree, command, exec session id) in `state.json` before the first poll.' \
           'Every report also states that managed hooks still run in the outside reviewer (accepted risk).' \
           'headless writers via `<codex> exec resume`, spawned helpers via `followup_task`'; do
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
           'the run'\''s one cross-review is layer 3' \
           'not to a later spec change' 'finding -> verdict' \
           'one-line reason per Critical or Important one' 'has no advisor' \
           'must re-ask at its new head' 'fresh reviewer' 'Reply-only workers: skip steps 3 and 6' \
           'Worktree gone: no follow-up; a fresh worker with its Restart brief' \
           'an ASK or DONE whose `Attempt` is not the current `attempt` is stale: log it, never accept it' \
           '`Attempt` is current' \
           'the re-entry line, the new `Attempt`' \
           'A fail-closed Start ASK: a fresh worker, new worktree.'; do
    grep -qF -- "$t" "$f" || fail coordinator "coordinator-checks.md missing '$t'"
  done
}

check_audit_rules() {
  local t f
  [ -f "$SKILL_MD" ] || { fail audit_rules "SKILL.md missing"; return; }
  for t in '## Log' 'Get-Date -Format o' 'never estimated or rounded' 'never a heredoc' \
           'has no advisor' 'advisor: none' \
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
  for t in '"fixed_by"' 'each approval reply' 'from the shell clock at write time' 'never with a heredoc' \
           'advisor: none (orchestrator-codex has no advisor)'; do
    grep -qF -- "$t" "$f" || fail audit_rules "run-records.md missing '$t'"
  done
}

check_native() {
  local f="$SKILL_DIR/references/native-mechanics.md" t
  [ -f "$f" ] || { fail native "native-mechanics.md missing"; return; }
  for t in 'spawn_agent' 'wait_agent' 'followup_task' 'interrupt_agent' 'list_agents' 'fork_turns' 'task_name' \
           'require_escalated' 'justification' 'write_stdin' '<codex> exec resume' 'thread_id' 'codex.cmd' \
           'git worktree add' '--add-dir' '~/.orchestrator-codex/runs' 'briefs/preflight.md' 'safe.directory' \
           'request_user_input_async' 'never ends a turn while' 'check-runner' '.exit' 'claude -p' \
           '--tools "Read,Grep,Glob"' '--strict-mcp-config' 'outside reviewer tools not restricted' '-s workspace-write' \
           'long path' 'reply only' "$S_BYPASS" "$S_PREFIX" \
           '<codex> exec -C' '`codex.cmd` on Windows, `codex` elsewhere' '(`exec resume` takes no `-s`)' \
           '<codex> exec resume <thread_id> --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl>' \
           'claude -p --safe-mode' 'managed-plugin hooks' 'a missing or non-zero `.exit`' \
           'a changed HEAD or tracked file voids the run' 'Only on a handle from your own session' '(equal to the SHA under check)' 'Real launch (after the roster)' \
           '`followup_task`, no re-entry line' \
           'opening with the re-entry line and the new `Attempt: <n>`' \
           '~/.orchestrator-codex/worktrees/<repo-slug>/<run>-preflight-<n>' '(`<n>`: next unused for this run, not `attempt`)' \
           '`justification: "<worker>: <action> <path>"`' 'one per command, never shared' \
           'justification per command `preflight-<n>: worktree add|mkdir|launch|remove <wt>`' \
           'justification per command `<name>: worktree add|mkdir|launch <wt>`' '(justification `<name>: resume <wt>`)' \
           'justification `<name>: check-runner <wt>`' "effort its tier's level per \`references/model-routing.md\`" \
           '`status --porcelain --untracked-files=no` (empty): a dirty or moved tree rejects the run' \
           'an incomplete `.out`/`.exit` pair' '(justification `<name>: outside review <wt>; managed hooks still run`)' \
           'Managed policy and managed-plugin hooks still run under `--safe-mode`.' \
           '`--safe-mode` skipping user hooks and plugins' 'launch record (with exec session id)'; do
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
    for t in 'skills/orchestrator-' '../' 'orchestrator-claude/references'; do
      grep -qF -- "$t" "$f" && fail self_contained "$(basename "$f") contains '$t'"
    done
  done < <(skill_files)
  return 0
}

# No-advisor allowlist: orchestrator-codex has no advisor capability. Every line mentioning "advisor" (any case) must
# equal, after trimming both ends, an approved WHOLE line listed under its file's `@<file>` header below (the
# documented no-advisor statements, the log field, the `## Advisor caps` heading and references to it, the claude -p
# tool-list note). Lines are compared whole, never stripped as substrings, so no new instruction can ride on an
# approved phrase. Editing an approved line means updating it here deliberately; never loosen this to a pattern.
# Read with `read -d ''`, not $(cat <<EOF): bash 3.2 mis-parses apostrophes in a heredoc inside $(...).
ADVISOR_OK=''
IFS= read -r -d '' ADVISOR_OK <<'EOF_ADVISOR' || true
@SKILL.md
| Hard | Architecture, spec or plan approval, changing an approved spec or frozen contract, scope cuts, conflicting sources, a stall | Decide alone from the evidence; log why, what you weighed, `advisor: none (orchestrator-codex has no advisor)`. |
orchestrator-codex has no advisor (`## Advisor caps` in `references/coordinator-checks.md`).
- <HH:MM> [Mechanical|Taste|Hard|Gate] <decision> — why: <…> — rejected: <…> — cost if wrong: <…> — advisor: none
@coordinator-checks.md
2. Decide alone (`## Advisor caps`). Then reply: approve (in reply `reply-<n>`, citing the ask copy), or the findings to fix first (in the plan ask, spec or plan), blocking ones marked, and that the lead must re-ask at its new head before continuing. Spec fixes the plan ask requests belong to that ask, not to a later spec change.
Re-check after "fix first": never let the lead proceed without that re-ask. You decide it alone, with no advisor, even after a redesign: read `git diff <old>..<new>` against each blocking finding, log `finding -> verdict` per finding, and log the approval as Hard. A self-reported fix table is a claim, not evidence. At most 2 fix rounds per ask; anything still open after that you rule yourself: name the fix, or approve with logged accepted risks.
## Advisor caps
orchestrator-codex has no advisor (the user's decision), so you decide every Hard call alone from the evidence (reports, diffs, the clarified brief) and log `advisor: none (orchestrator-codex has no advisor)`; the layer-3 cross-model review is the independent check.
@native-mechanics.md
`--safe-mode` skips project hooks (probed). It cannot run git: for reviewers, save `git diff <base>..<head>` (integration: its range) to `reports/<name>.diff` and name it in `{{inputs}}`. Its `Verify with:` check-runner in that worktree finishes before the reviewer launches. Save the JSON result's text to `reports/<name>.md`. It reports or uses any tool beyond Read, Grep, Glob (and a read-only advisor), or the CLI rejects the flags: `reduced coverage: same-vendor review (outside reviewer tools not restricted)`.
@research-and-clarify.md
A research or doc task logs `size: research` instead of a size class. Its final recommendation is a Hard decision, made alone from the evidence and logged `advisor: none (orchestrator-codex has no advisor)` before it goes into `clarified-brief.md`.
- **Repo-bound judgment:** your own Hard call. orchestrator-codex has no advisor: decide alone from the read-only workers' evidence (file:line, command output), log the reasons and what you weighed, with `advisor: none (orchestrator-codex has no advisor)`.
@review-and-parallel.md
- valid trade-off (real, but the current choice is defensible): decide (Taste or Hard, alone; `## Advisor caps` in `references/coordinator-checks.md`); log it; fix only if reversed.
@run-records.md
- Hard entries log `advisor: none (orchestrator-codex has no advisor)` and the evidence weighed.
EOF_ADVISOR

# Remove the approved bypass and prefix_rule sentences, then fail on any remaining guarded term; every advisor mention
# must be an approved whole line of its own file.
check_safety() {
  local f="$SKILL_DIR/references/native-mechanics.md" t out
  [ -f "$f" ] || fail safety "native-mechanics.md missing"
  if [ -f "$f" ]; then
    grep -qF -- "$S_BYPASS" "$f" || fail safety "native-mechanics.md lacks the approved bypass sentence"
    grep -qF -- "$S_PREFIX" "$f" || fail safety "native-mechanics.md lacks the approved prefix_rule sentence"
  fi
  while IFS= read -r f; do
    out=$(S1="$S_BYPASS" S2="$S_PREFIX" OK="$ADVISOR_OK" BASE="$(basename "$f")" TERMS='--dangerously-skip-permissions
bypassPermissions
--dangerously-bypass-approvals-and-sandbox
danger-full-access
--approve-for-me
worktree remove --force
prefix_rule' perl -0777 -ne '
        for my $s ($ENV{S1}, $ENV{S2}) { s/\Q$s\E//g }
        for my $w (split /\n/, $ENV{TERMS}) { print "$w\n" if index($_, $w) >= 0 }
        # No-advisor amendment: these terms are forbidden anywhere, case-insensitive.
        my $lc = lc $_;
        for my $w ("advisor-fallback", "advisor fallback", "consult the advisor") { print "$w\n" if index($lc, $w) >= 0 }
        # Advisor capability: each mentioning line, trimmed, must equal an approved whole line for this file.
        my (%ok, $cur);
        for my $ap (split /\n/, $ENV{OK}) {
          $ap =~ s/^\s+|\s+$//g;
          if ($ap =~ /^\@(\S+)$/) { $cur = $1; next }
          $ok{"$cur\n$ap"} = 1 if defined $cur && length $ap;
        }
        for my $ln (split /\n/, $_) {
          my $t = $ln; $t =~ s/^\s+|\s+$//g;
          next unless $t =~ /advisor/i;
          print "advisor mention outside the no-advisor allowlist: " . substr($t, 0, 80) . "\n" unless $ok{"$ENV{BASE}\n$t"};
        }' "$f")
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
