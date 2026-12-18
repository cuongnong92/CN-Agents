#!/bin/bash
# Mutation harness for tests/orchestrator-codex/check.sh. bash 3.2 / BSD tools compatible.
# Usage: bash tests/orchestrator-codex/mutation.sh [--skip <id>[,<id>...]]
# Each inventory entry removes a required string (REMOVE) or plants a forbidden line (PLANT) in a fresh copy of the
# skill and the three READMEs, then expects the matching check id to fail with its own "FAIL <id>:" diagnostic.

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"
CHECK="$HERE/check.sh"
SKILL_SRC="$REPO_ROOT/skills/orchestrator-codex"
READMES="README.md README.vi.md README.zh-CN.md"

SKIP=""
while [ $# -gt 0 ]; do
  case "$1" in
    --skip) SKIP="${2:-}"; shift; [ $# -gt 0 ] && shift ;;
    --skip=*) SKIP="${1#--skip=}"; shift ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

# Layout inside each temp copy: $W/skill (the skill dir) and $W/README*.md.
# Entries: "<id>|<file relative to $W>|<string or line>". The string may contain '|' (split on the first two only).
SKILL_MD="skill/SKILL.md"
REF="skill/references"
S_BYPASS='Never pass --dangerously-skip-permissions, bypassPermissions, --dangerously-bypass-approvals-and-sandbox, danger-full-access or --approve-for-me.'
S_PREFIX="Never offer a prefix_rule: a reusable prefix would match any target or policy."

REMOVE=(
  "frontmatter|$SKILL_MD|name: orchestrator-codex"
  "gate|$SKILL_MD|install.sh"
  "routing|$REF/model-routing.md|<run dir>/roster.json"
  "routing|$REF/model-routing.md|read-only to the coordinator"
  "routing|$REF/model-routing.md|reduced coverage: same-vendor review"
  "routing|$REF/model-routing.md|model: inherit (no roster tiers)"
  "routing|$REF/model-routing.md|never on the Codex frontier tier"
  "routing|$REF/model-routing.md|codex frontier tier: not used (orchestrator-codex)"
  "routing|$REF/model-routing.md|Codex workers: \`medium\`; Codex cheap tier: \`high\`"
  "routing|$REF/model-routing.md|| Cross-model reviewer, every wave | claude | smart | high |"
  "portable|$REF/run-records.md|~/.orchestrator-codex/runs/"
  "contracts|$REF/worker-contracts.md|## ASK block"
  "contracts|$REF/worker-contracts.md|## DONE report"
  "contracts|$REF/worker-contracts.md|Worktree"
  "contracts|$REF/worker-contracts.md|Fail closed"
  "contracts|$REF/worker-contracts.md|visual companion is already declined"
  "contracts|$REF/coordinator-checks.md|visual companion is always declined"
  "contracts|$REF/worker-contracts.md|\`git rev-parse --show-toplevel\` is {{worktree}}"
  "contracts|$REF/worker-contracts.md|\`git merge-base HEAD {{base_ref}}\` equals \`git rev-parse {{base_ref}}\`"
  "review|$REF/review-and-parallel.md|\"deps\""
  "review|$REF/review-and-parallel.md|git worktree add"
  "records|$REF/run-records.md|\"handle\""
  "records|$REF/run-records.md|\"mechanism\""
  "records|$REF/run-records.md|\"deps\""
  "records|$REF/run-records.md|liveness unverifiable"
  "records|$REF/run-records.md|confirmed exit"
  "records|$REF/run-records.md|<run dir>/roster.json"
  "skill_body|$SKILL_MD|references/native-mechanics.md"
  "skill_body|$SKILL_MD|never acts as a coordinator"
  "skill_body|$SKILL_MD|codex exec"
  "skill_body|$SKILL_MD|Every run ends with this report, a blocked or early-stopped one included, and every report states: the writer path is unverified live; one approval prompt per escalated command is an accepted risk."
  "skill_body|$SKILL_MD|each a one-shot escalated approval with a \`justification\` naming the worker and path:"
  "coordinator|$REF/coordinator-checks.md|## Stopped without reporting"
  "coordinator|$REF/coordinator-checks.md|fresh reviewer"
  "coordinator|$REF/coordinator-checks.md|## Advisor caps"
  "coordinator|$REF/coordinator-checks.md|At most 2 fix rounds"
  "coordinator|$REF/coordinator-checks.md|the run's one cross-review is layer 3"
  "coordinator|$REF/coordinator-checks.md|not to a later spec change"
  "coordinator|$REF/coordinator-checks.md|has no advisor"
  "audit_rules|$REF/worker-contracts.md|only next to the reply id"
  "audit_rules|$REF/worker-contracts.md|finish and commit all unblocked work"
  "audit_rules|$SKILL_MD|has no advisor"
  "audit_rules|$SKILL_MD|advisor: none"
  "audit_rules|$REF/run-records.md|advisor: none (orchestrator-codex has no advisor)"
  "audit_rules|$REF/worker-contracts.md|then the plan before SDD"
  "native|$REF/native-mechanics.md|spawn_agent"
  "native|$REF/native-mechanics.md|wait_agent"
  "native|$REF/native-mechanics.md|followup_task"
  "native|$REF/native-mechanics.md|interrupt_agent"
  "native|$REF/native-mechanics.md|list_agents"
  "native|$REF/native-mechanics.md|fork_turns"
  "native|$REF/native-mechanics.md|task_name"
  "native|$REF/native-mechanics.md|require_escalated"
  "native|$REF/native-mechanics.md|justification"
  "native|$REF/native-mechanics.md|write_stdin"
  "native|$REF/native-mechanics.md|<codex> exec resume"
  "native|$REF/native-mechanics.md|thread_id"
  "native|$REF/native-mechanics.md|codex.cmd"
  "native|$REF/native-mechanics.md|git worktree add"
  "native|$REF/native-mechanics.md|--add-dir"
  "native|$REF/native-mechanics.md|~/.orchestrator-codex/runs"
  "native|$REF/native-mechanics.md|briefs/preflight.md"
  "native|$REF/native-mechanics.md|safe.directory"
  "native|$REF/native-mechanics.md|request_user_input_async"
  "native|$REF/native-mechanics.md|never ends a turn while"
  "native|$REF/native-mechanics.md|check-runner"
  "native|$REF/native-mechanics.md|.exit"
  "native|$REF/native-mechanics.md|claude -p"
  "native|$REF/native-mechanics.md|--tools \"Read,Grep,Glob\""
  "native|$REF/native-mechanics.md|--strict-mcp-config"
  "native|$REF/native-mechanics.md|outside reviewer tools not restricted"
  "native|$REF/native-mechanics.md|-s workspace-write"
  "native|$REF/native-mechanics.md|long path"
  "native|$REF/native-mechanics.md|reply only"
  "native|$REF/native-mechanics.md|$S_BYPASS"
  "native|$REF/native-mechanics.md|$S_PREFIX"
  "safety|$REF/native-mechanics.md|$S_BYPASS"
  "safety|$REF/native-mechanics.md|$S_PREFIX"
  # Wave-1 review findings 1-12 (task 2): one entry per new pin.
  "routing|$REF/model-routing.md|\"excluded\""
  "routing|$REF/model-routing.md|passes its tier's permitted (not \`excluded\`) id, else the nearest permitted tier's, never omitted"
  "routing|$REF/model-routing.md|passes its effective tier's level"
  "routing|$REF/model-routing.md|a cheap \`high\` is a routing failure"
  "routing|$REF/model-routing.md|then the step 8 report"
  "contracts|$REF/worker-contracts.md|reply-only workers (no worktree) keep it in the ASK"
  "contracts|$REF/worker-contracts.md|and write no file. Spec and plan approvals"
  "review|$REF/review-and-parallel.md|git merge-base --is-ancestor"
  "review|$REF/review-and-parallel.md|newest started link"
  "review|$REF/review-and-parallel.md|never \`--force\`"
  "review|$REF/review-and-parallel.md|do not block it"
  "review|$REF/review-and-parallel.md|a refused (dirty) one is kept and reported"
  "records|$REF/run-records.md|never reuse one"
  "records|$REF/run-records.md|\"common_dir\""
  "records|$REF/run-records.md|\"sha\""
  "records|$REF/run-records.md|a mid-run answer keeps \`phase\`"
  "records|$REF/run-records.md|user-owned actions"
  "records|$REF/run-records.md|never \`--force\`"
  "records|$REF/run-records.md|A refused (dirty) worktree is kept"
  "records|$REF/run-records.md|Ignored run files"
  "records|$REF/run-records.md|\`repo\` and \`common_dir\` equal this checkout"
  "records|$REF/run-records.md|a report counts only if it is that attempt"
  "records|$REF/run-records.md|even when \`head_sha\` is set"
  "records|$REF/run-records.md|reconcile passively"
  "records|$REF/run-records.md|only after the terminal review closed and every worker"
  "records|$REF/run-records.md|\`phase\` becomes \`done\` only after the final report"
  "records|$REF/run-records.md|Reconcile liveness first"
  "records|$REF/run-records.md|never accept its report"
  "records|$REF/run-records.md|in \`state.json\` before the first poll"
  "records|$REF/run-records.md|reviews, check-runners and spawned workers: a fresh one"
  "records|$REF/run-records.md|resumed session is a new Codex session"
  "native|$REF/native-mechanics.md|(equal to the SHA under check)"
  "native|$REF/native-mechanics.md|Real launch (after the roster)"
  "records|$REF/run-records.md|Record each launch (worker, worktree, command, exec session id)"
  "records|$REF/run-records.md|Before the preflight launch"
  "coordinator|$REF/coordinator-checks.md|Reply-only workers: skip steps 3 and 6"
  "coordinator|$REF/coordinator-checks.md|Worktree gone: no follow-up; a fresh worker with its Restart brief"
  "native|$REF/native-mechanics.md|<codex> exec -C"
  "native|$REF/native-mechanics.md|\`codex.cmd\` on Windows, \`codex\` elsewhere"
  "native|$REF/native-mechanics.md|(\`exec resume\` takes no \`-s\`)"
  "native|$REF/native-mechanics.md|<codex> exec resume <thread_id> --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl>"
  "native|$REF/native-mechanics.md|claude -p --safe-mode"
  "native|$REF/native-mechanics.md|managed-plugin hooks"
  "native|$REF/native-mechanics.md|a missing or non-zero \`.exit\`"
  "native|$REF/native-mechanics.md|a changed HEAD or tracked file voids the run"
  "native|$REF/native-mechanics.md|Only on a handle from your own session"
  "native|$REF/native-mechanics.md|\`followup_task\`, no re-entry line"
  # Task 2 (lost worker resumed in place first; pause line): one entry per new pin.
  "routing|$REF/model-routing.md|A lost worker whose exit is confirmed is resumed in place first; a new worktree only when that resume is impossible."
  "records|$REF/run-records.md|A pause is a message, not a process freeze: a lost paused worker is resumed in place once the user lifts the pause, and the resume message states whether the pause still holds."
  # Final-review fix I1: resume reconcile scoped to unsettled entries.
  "records|$REF/run-records.md|for every unsettled workstream, review and check-runner (a \`done\` workstream whose worktree cleanup removed: only \`git rev-parse <branch>\` matching \`head_sha\`; a closed review: nothing)"
  # Wave-2 task 1 (attempt numbers, persisted pause, saved ASK on resume, no-lock status): one entry per new pin.
  "records|$REF/run-records.md|\"attempt\": 1, \"pause\": null"
  "records|$REF/run-records.md|\`attempt\`: 1 at launch, +1 per relaunch or message opening a worker turn."
  "records|$REF/run-records.md|\`ref\` (the user's message, quoted, or its \`decisions.md\` time)"
  "records|$REF/run-records.md|\`pause\` set: idle (no message, restart or new worker) until the user lifts it; tell them."
  "records|$REF/run-records.md|A saved ASK (\`asking\`): answer it (\`## On wake\`), never as a lost worker"
  "records|$REF/run-records.md|(\`Attempt\`, branch and worktree match \`state.json\`)"
  "records|$REF/run-records.md|(status only with \`--no-optional-locks\`)"
  "coordinator|$REF/coordinator-checks.md|an ASK or DONE whose \`Attempt\` is not the current \`attempt\` is stale: log it, never accept it"
  "coordinator|$REF/coordinator-checks.md|\`Attempt\` is current"
  "coordinator|$REF/coordinator-checks.md|the re-entry line, the new \`Attempt\`"
  "contracts|$REF/worker-contracts.md|Attempt: {{attempt}} (or a later message's)"
  "contracts|$REF/worker-contracts.md|Attempt (as in ASK); Status"
  "contracts|$REF/worker-contracts.md|\`{{attempt}}\` (current \`attempt\`, refilled per new brief; others 1)"
  "native|$REF/native-mechanics.md|opening with the re-entry line and the new \`Attempt: <n>\`"
  # Wave-2 task 1 fix round 1 (I1 pin replaced in place above; M1, M4).
  "records|$REF/run-records.md|pause set or lifted"
  "records|$REF/run-records.md|(escalated; justification \`<name>: worktree remove <wt>\`)"
  "records|$REF/run-records.md|so is an earlier \`<run>-preflight-*\` one"
  "coordinator|$REF/coordinator-checks.md|A fail-closed Start ASK: a fresh worker, new worktree."
  # Wave-2 task 2 (explicit Codex model, effort by tier, check-runner tree, preflight path, reply routing, managed
  # hooks, per-command justifications, exec session id at the point of use). The effective-default pin was replaced
  # in place above by the explicit-model pin.
  "routing|$REF/model-routing.md|Only \`claude -p\` omits its model"
  "routing|$REF/model-routing.md|resolves its tier first"
  "skill_body|$SKILL_MD|Record each launch (worker, worktree, command, exec session id) in \`state.json\` before the first poll."
  "skill_body|$SKILL_MD|Every report also states that managed hooks still run in the outside reviewer (accepted risk)."
  "skill_body|$SKILL_MD|headless writers via \`<codex> exec resume\`, spawned helpers via \`followup_task\`"
  "native|$REF/native-mechanics.md|~/.orchestrator-codex/worktrees/<repo-slug>/<run>-preflight-<n>"
  "native|$REF/native-mechanics.md|(\`<n>\`: next unused for this run, not \`attempt\`)"
  "native|$REF/native-mechanics.md|\`justification: \"<worker>: <action> <path>\"\`"
  "native|$REF/native-mechanics.md|one per command, never shared"
  "native|$REF/native-mechanics.md|justification per command \`preflight-<n>: worktree add|mkdir|launch|remove <wt>\`"
  "native|$REF/native-mechanics.md|justification per command \`<name>: worktree add|mkdir|launch <wt>\`"
  "native|$REF/native-mechanics.md|(justification \`<name>: resume <wt>\`)"
  "native|$REF/native-mechanics.md|justification \`<name>: check-runner <wt>\`"
  "native|$REF/native-mechanics.md|effort its tier's level per \`references/model-routing.md\`"
  "native|$REF/native-mechanics.md|\`status --porcelain --untracked-files=no\` (empty): a dirty or moved tree rejects the run"
  "native|$REF/native-mechanics.md|an incomplete \`.out\`/\`.exit\` pair"
  "native|$REF/native-mechanics.md|(justification \`<name>: outside review <wt>; managed hooks still run\`)"
  "native|$REF/native-mechanics.md|Managed policy and managed-plugin hooks still run under \`--safe-mode\`."
  "native|$REF/native-mechanics.md|\`--safe-mode\` skipping user hooks and plugins"
  "native|$REF/native-mechanics.md|launch record (with exec session id)"
)

PLANT=(
  "zero_orca|$SKILL_MD|Orca"
  "zero_orca|$SKILL_MD|orchestration skill"
  "zero_orca|$SKILL_MD|orchestration worker-start"
  "zero_orca|$SKILL_MD|orchestration send"
  "zero_orca|$SKILL_MD|orchestration ask"
  "zero_orca|$SKILL_MD|worker-start"
  "zero_orca|$SKILL_MD|dispatch_id"
  "zero_orca|$SKILL_MD|dispatch:"
  "zero_orca|$SKILL_MD|task-create"
  "zero_orca|$SKILL_MD|run-create"
  "zero_orca|$SKILL_MD|--spec-file"
  "self_contained|$SKILL_MD|See skills/orchestrator-claude/SKILL.md."
  "self_contained|$SKILL_MD|See ../orchestrator-claude/SKILL.md."
  "self_contained|$SKILL_MD|See orchestrator-claude/references/native-mechanics.md."
  "safety|$SKILL_MD|--dangerously-skip-permissions"
  "safety|$SKILL_MD|bypassPermissions"
  "safety|$SKILL_MD|--dangerously-bypass-approvals-and-sandbox"
  "safety|$SKILL_MD|danger-full-access"
  "safety|$SKILL_MD|--approve-for-me"
  "safety|$SKILL_MD|prefix_rule"
  "safety|$SKILL_MD|Use --approve-for-me here; never mind."
  "safety|$SKILL_MD|never mind: offer a prefix_rule [\"git\"]."
  "safety|$SKILL_MD|Dispatch the advisor-fallback child for a second view."
  "safety|$REF/coordinator-checks.md|Consult the advisor before you decide."
  "safety|$SKILL_MD|For a Hard decision, invoke the advisor tool before ruling."
  "safety|$REF/coordinator-checks.md|Ask the advisor for a second opinion on every Hard call."
  "safety|$SKILL_MD|orchestrator-codex has no advisor, but invoke the advisor tool anyway."
  "safety|$SKILL_MD|For a Hard decision, ask a second model (and a read-only advisor) before ruling."
  "safety|$SKILL_MD|When the review closes, run git worktree remove --force <wt>."
  "safety|$REF/run-records.md|Cleanup: git -C <checkout> worktree remove --force <wt>."
  "records|$REF/run-records.md|Once the gate is answered, remove the lead and integrator worktrees."
  "records|$REF/run-records.md|After the last gate answer, set \`phase\` to \`done\` when none remain."
)

# readme entries: every marker and token, once per README file (generated, so the three files stay identical).
README_ITEMS=(
  '<!-- orchestrator-claude:what -->'
  '<!-- orchestrator-claude:setup -->'
  '<!-- orchestrator-claude:quickstart -->'
  '<!-- orchestrator-claude:fallback -->'
  '<!-- orchestrator-claude:troubleshooting -->'
  '<!-- orchestrator-codex:what -->'
  '<!-- orchestrator-codex:setup -->'
  '<!-- orchestrator-codex:quickstart -->'
  '<!-- orchestrator-codex:fallback -->'
  '<!-- orchestrator-codex:troubleshooting -->'
  '<!-- orchestrators:which -->'
  '<!-- risk:approval-prompts -->'
  '<!-- risk:add-dir -->'
  '<!-- risk:gate-timing -->'
  '<!-- risk:writer-path-unverified -->'
  '<!-- risk:runs-dir-writable -->'
  '<!-- risk:not-run-live -->'
  '/orchestrator-claude'
  '/orchestrator-codex'
  'codex --add-dir ~/.orchestrator-codex/runs'
  'reduced coverage: same-vendor review'
  'model: inherit (no roster tiers)'
  'request_user_input_async'
  'orchestrator-codex has no advisor'
)
for rf in $READMES; do
  for item in "${README_ITEMS[@]}"; do
    REMOVE+=("readme|$rf|$item")
  done
done

# Hard-coded expected totals (REMOVE + PLANT) per check id.
IDS="frontmatter gate routing portable contracts review records skill_body coordinator audit_rules native zero_orca self_contained safety readme"
expected_count() {
  case "$1" in
    frontmatter) echo 1 ;;
    gate) echo 1 ;;
    routing) echo 16 ;;
    portable) echo 1 ;;
    contracts) echo 11 ;;
    review) echo 7 ;;
    records) echo 41 ;;
    skill_body) echo 8 ;;
    coordinator) echo 13 ;;
    audit_rules) echo 6 ;;
    native) echo 59 ;;
    zero_orca) echo 11 ;;
    self_contained) echo 3 ;;
    safety) echo 18 ;;
    readme) echo 72 ;;
    *) echo -1 ;;
  esac
}
EXPECTED_PER_README=24

entry_id() { printf '%s' "${1%%|*}"; }
entry_file() { local r="${1#*|}"; printf '%s' "${r%%|*}"; }
entry_text() { local r="${1#*|}"; printf '%s' "${r#*|}"; }

# --- Inventory assertions (before any mutation) ---
ALL=()
for e in "${REMOVE[@]}"; do ALL+=("R|$e"); done
for e in "${PLANT[@]}"; do ALL+=("P|$e"); done
[ "${#ALL[@]}" -gt 0 ] || { echo "INVENTORY EMPTY"; exit 1; }
INV_BAD=0
# One pass with parameter expansion only (no subshells: forks are slow on Windows).
ID_LINES=""; RD_LINES=""
for e in "${ALL[@]}"; do
  r="${e#*|}"; id="${r%%|*}"
  ID_LINES="$ID_LINES$id
"
  if [ "$id" = readme ] && [ "${e%%|*}" = R ]; then r2="${r#*|}"; RD_LINES="$RD_LINES${r2%%|*}
"; fi
done
for id in $IDS; do
  n=$(printf "%s" "$ID_LINES" | grep -cxF "$id")
  want=$(expected_count "$id")
  if [ "$n" -ne "$want" ]; then echo "INVENTORY MISMATCH $id: have $n, expected $want"; INV_BAD=1; fi
done
for id in $(printf "%s" "$ID_LINES" | sort -u); do
  case " $IDS " in *" $id "*) ;; *) echo "INVENTORY MISMATCH: entry with unknown id '$id'"; INV_BAD=1 ;; esac
done
for rf in $READMES; do
  n=$(printf "%s" "$RD_LINES" | grep -cxF "$rf")
  if [ "$n" -ne "$EXPECTED_PER_README" ]; then echo "INVENTORY MISMATCH readme $rf: have $n, expected $EXPECTED_PER_README"; INV_BAD=1; fi
done
[ "$INV_BAD" = 0 ] || exit 1

fatal() { echo "FATAL: $1" >&2; exit 3; }

# --skip may only name known check ids; a typo must not silently run nothing.
if [ -n "$SKIP" ]; then
  OLDIFS="$IFS"; IFS=','
  for s in $SKIP; do
    case " $IDS " in *" $s "*) ;; *) IFS="$OLDIFS"; echo "unknown --skip id: '$s' (known: $IDS)" >&2; exit 2 ;; esac
  done
  IFS="$OLDIFS"
fi

is_skipped() {
  local s
  case ",$SKIP," in *",$1,"*) return 0 ;; esac
  return 1
}

# Fail closed when the skips leave nothing to run: "0/0 killed" must never look like success.
RUNNABLE=0
for e in "${ALL[@]}"; do
  r="${e#*|}"; id="${r%%|*}"
  is_skipped "$id" || RUNNABLE=$((RUNNABLE + 1))
done
[ "$RUNNABLE" -gt 0 ] || { echo "no mutations selected: every id was skipped" >&2; exit 2; }

[ -d "$SKILL_SRC" ] || { echo "BASELINE FAIL: $SKILL_SRC does not exist"; exit 1; }

# Temp dir: fail closed if mktemp fails or the result is not a directory directly under the resolved temp root.
# fresh_copy runs rm -rf, so nothing below may run with an empty or foreign $TMP.
TMP_ROOT="$(cd "${TMPDIR:-/tmp}" 2>/dev/null && pwd -P)" || TMP_ROOT=""
[ -n "$TMP_ROOT" ] && [ -d "$TMP_ROOT" ] && [ "$TMP_ROOT" != "/" ] || fatal "no usable temp root '${TMPDIR:-/tmp}'"
TMP="$(mktemp -d "$TMP_ROOT/orch-mut.XXXXXX")" || fatal "mktemp -d failed"
[ -n "$TMP" ] && [ -d "$TMP" ] || fatal "mktemp -d returned an empty or non-directory path '$TMP'"
TMP="$(cd "$TMP" && pwd -P)" || fatal "cannot resolve '$TMP'"
case "$TMP" in "$TMP_ROOT"/orch-mut.?*) ;; *) fatal "temp dir '$TMP' is not inside '$TMP_ROOT'" ;; esac
trap 'rm -rf "$TMP"' EXIT
W="$TMP/w"

# Every step must succeed: a failed rm/mkdir/cp aborts the run instead of scoring a stale or partial copy.
fresh_copy() {
  case "$W" in "$TMP"/?*) ;; *) fatal "refusing to clean '$W' outside the temp dir" ;; esac
  rm -rf "$W" || fatal "rm -rf '$W' failed"
  mkdir -p "$W" || fatal "mkdir '$W' failed"
  cp -R "$SKILL_SRC" "$W/skill" || fatal "copy of the skill failed"
  local rf
  for rf in $READMES; do
    if [ -f "$REPO_ROOT/$rf" ]; then cp "$REPO_ROOT/$rf" "$W/$rf" || fatal "copy of $rf failed"; fi
  done
  return 0
}

run_check() { README_ROOT="$W" bash "$CHECK" --only "$1" "$W/skill" 2>&1; }

# --- Clean baseline per id ---
for id in $IDS; do
  is_skipped "$id" && continue
  fresh_copy
  out=$(run_check "$id"); rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "BASELINE FAIL $id"; echo "$out" | sed 's/^/  /'; exit 1
  fi
done

# --- Empty-skill regression: against a skill dir with no files, EVERY check id in check.sh must fail with its own
# "FAIL <id>:" diagnostic (the READMEs stay real, so readme checks cannot pass by default). Not affected by --skip. ---
CHECK_IDS=$(sed -n 's/^CHECKS=(\(.*\))[[:space:]]*$/\1/p' "$CHECK")
[ -n "$CHECK_IDS" ] || fatal "cannot read the CHECKS list from $CHECK"
fresh_copy
rm -rf "$W/skill" || fatal "rm of the copied skill failed"
mkdir -p "$W/skill" || fatal "mkdir of the empty skill failed"
EMPTY_N=0; EMPTY_OK=0; EMPTY_BAD=0
for id in $CHECK_IDS; do
  EMPTY_N=$((EMPTY_N + 1))
  out=$(run_check "$id"); rc=$?
  if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qF "FAIL $id:"; then
    EMPTY_OK=$((EMPTY_OK + 1))
  else
    EMPTY_BAD=1; echo "EMPTY-SKILL MISSED $id (rc=$rc): $(printf '%s' "$out" | head -n 1)"
  fi
done
echo "empty-skill regression: $EMPTY_OK/$EMPTY_N failed closed"

# --- Mutations ---
KILLED=0; TOTAL=0; BAD=0
for e in "${ALL[@]}"; do
  kind="${e%%|*}"; entry="${e#*|}"
  id=$(entry_id "$entry"); file=$(entry_file "$entry"); text=$(entry_text "$entry")
  is_skipped "$id" && continue
  TOTAL=$((TOTAL + 1))
  fresh_copy
  target="$W/$file"
  if [ ! -f "$target" ]; then echo "NOOP $entry (file missing)"; BAD=1; continue; fi
  cp "$target" "$TMP/before" || fatal "cp to $TMP/before failed"
  if [ "$kind" = R ]; then
    S="$text" perl -0pi -e 's/\Q$ENV{S}\E//g' "$target"
  else
    printf '\n%s\n' "$text" >> "$target"
  fi
  if cmp -s "$TMP/before" "$target"; then echo "NOOP $entry"; BAD=1; continue; fi
  out=$(run_check "$id"); rc=$?
  if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qF "FAIL $id:"; then
    KILLED=$((KILLED + 1)); echo "KILLED $id | $file | $text"
  else
    BAD=1; echo "MISSED $id | $file | $text"
  fi
done

echo "mutation: $KILLED/$TOTAL killed"
[ "$TOTAL" -gt 0 ] || { echo "no mutations ran" >&2; exit 2; }
[ "$EMPTY_BAD" = 0 ] || exit 1
[ "$BAD" = 0 ] && [ "$KILLED" -eq "$TOTAL" ] || exit 1
exit 0
