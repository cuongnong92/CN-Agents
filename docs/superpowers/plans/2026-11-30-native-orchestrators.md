# Native Orchestrators Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add two self-contained skills, `skills/orchestrator-claude/` and `skills/orchestrator-codex/`, that port the
orchestrator-orca coordinator onto Claude Code's and Codex's native tools, with checks, paper scenarios and README docs.

**Architecture:** Each skill is Markdown only: `SKILL.md` plus seven references (the six orca topics and a new
`native-mechanics.md`). Each has a bash 3.2 `check.sh` (structure, budgets, required and forbidden strings) and a
`mutation.sh` that proves every new check fails when its string is removed or a forbidden string is planted. Paper
scenarios (baseline without the skill, then with it) are the writing-skills RED/GREEN evidence.

**Tech Stack:** Markdown; bash 3.2 + BSD tools + perl for checks; PowerShell for the install test.

**Spec:** `docs/superpowers/specs/2026-11-30-native-orchestrators-design.md` (approved at 476f98b, amended at fb61751).
Every task reads the spec sections it names; the spec is the source of every mechanic, value and wording rule.

## Global Constraints

- English everywhere except README.vi.md (Vietnamese) and README.zh-CN.md (Simplified Chinese) content.
- `skills/orchestrator-orca/**` and `tests/orchestrator-orca/**` byte-for-byte unchanged; `bash tests/orchestrator-orca/check.sh` prints `OK`.
- Never edit: `skills/ask-chatgpt/**`, `install.sh`, `install.ps1`, `status.md`, anything outside the repo. Never run `install.sh` / `install.ps1`.
- Skill budgets: `SKILL.md` <= 1300 words, each `references/*.md` <= 1200 words (`wc -w`).
- No model ids matching `claude-(fable|opus|sonnet|haiku)-<digit>` or `gpt-<digit>` in skill files; no alias-to-tier mapping; no fixed user language; no `<<` inside fenced code; no `|| echo` in fenced code.
- Zero Orca: no `orca` (any case) anywhere in either skill folder; neither skill references the other's files or any `../` path.
- Commands written into skills: single lines, prompt as an argument naming a file, absolute paths, valid in PowerShell and bash.
- Each skill names no bypass flag (`--dangerously-bypass-approvals-and-sandbox`, `danger-full-access`, `--approve-for-me`, `--dangerously-skip-permissions`, `bypassPermissions`) except on a line that says never; the Codex skill never offers a `prefix_rule`; the Claude skill mentions the `Workflow` tool only on a line that says never.
- README.md keeps the two sentences `only ever picks \`medium\` or \`high\`` and `Frontier models always run at \`medium\`` (orca check `readme_effort`).
- Tests are never weakened, skipped or deleted to get green.
- Commit locally only; no push, PR or merge.
- graphify: `graphify-out/` does not exist in this worktree; skip the graphify rule here (best effort per coordinator ruling).

## Review Focus

1. A Claude coordinator started from a linked worktree (not the main checkout): the identity check must use the main checkout for the location test and the user's checkout for the "is not" test (spec 7.3 step 1). Pinned: Task 3 `native` strings `git rev-parse --git-common-dir` and `is not the user's checkout`; scenario C7.
2. A worker that asks before doing any work (early ASK): the start commit must precede the ASK (spec C5, 7.3). Pinned: Task 3 `native` string `git commit --allow-empty`; scenario C7.
3. A Codex coordinator not started with `--add-dir`: preflight must stop with the restart instruction, never write records elsewhere (spec 8.3 item 4). Pinned: Task 7 `native` strings `--add-dir` and `~/.orchestrator-codex/runs`; scenario X7.
4. A gate item raised while a Codex headless worker runs and `request_user_input_async` is absent: park and wait for settle, never end the turn with a worker running (spec 8.5). Pinned: Task 7 `native` string `request_user_input_async` and `never ends a turn while`; scenario X5.
5. The outside CLI is missing: reduced coverage is logged, never a pass (spec 7.5, 8.7). Pinned: both `routing` checks require `reduced coverage: same-vendor review`; scenarios C4/X4.

---

## File Structure

| Path | Responsibility |
|---|---|
| `tests/orchestrator-claude/check.sh` | Structural and string checks for the Claude skill (ids below). |
| `tests/orchestrator-claude/mutation.sh` | Proves each new check catches its removed/planted string. |
| `tests/orchestrator-claude/scenarios.md` | Paper scenarios C1-C9 with pass criteria. |
| `tests/orchestrator-claude/results/{baseline,with-skill,mutation}.md|txt` | Evidence. |
| `skills/orchestrator-claude/SKILL.md` + `references/{worker-contracts,coordinator-checks,model-routing,review-and-parallel,run-records,research-and-clarify,native-mechanics}.md` | The Claude skill (spec 6, 7, 9). |
| `tests/orchestrator-codex/*`, `skills/orchestrator-codex/*` | Same layout for Codex (spec 6, 8, 9). |
| `README.md`, `README.vi.md`, `README.zh-CN.md` | Docs for both skills (spec 10). |

## check.sh interface (both skills)

Copy `tests/orchestrator-orca/check.sh` as the base: same CLI (`--only <id>[,<id>...]`, optional skill dir argument),
same `fail`/`skill_files`/`OK`/`<n> failures` output and exit codes, bash 3.2 compatible. Changes:

- `SKILL_DIR` default `skills/orchestrator-<vendor>`; frontmatter name and description must name `orchestrator-<vendor>`.
- `README_ROOT="${README_ROOT:-$REPO_ROOT}"` used by `readme` and `readme_effort`.
- Drop `orca_live`. Keep `readme_effort` unchanged (it reads README.md).
- Check ids, in order: `exists frontmatter links budget english no_heredoc gate routing portable contracts research review records skill_body readme_effort coordinator audit_rules native zero_orca self_contained safety readme`.

Required strings per check (exact substrings, `grep -F`; headings with `grep -xF`). `<v>` is `claude` or `codex`.

| Check | File | Strings |
|---|---|---|
| gate | SKILL.md | orca's keywords (`push merge deploy publish force-push credentials immediately`) plus `install.sh` |
| routing | model-routing.md | `## Roster`, `roster.json`, `agent default`, `## Vendor choice`, `one tier up`, `Outside agent`, `reduced coverage: same-vendor review`, `Never from memory`, `Only \`medium\` and \`high\``, `always \`medium\`, never raised`, `Plan challenge`, `model: inherit (no roster tiers)` |
| portable | as orca, with run dir `~/.orchestrator-<v>/runs/` in run-records.md; no legacy-dir string required | |
| contracts | worker-contracts.md | headings `## Lead brief`, `## Specialist brief`, `## Reviewer brief`, `## ChatGPT delegate brief`, `## Advisor-fallback brief`, `## ASK block`, `## DONE report`; strings `Unverified`, `Result`, `Failed or skipped`, `Also changed`, `head SHA`, `Worktree`, `never weaken, skip or delete a test`, `Your human partner`, `coordinator`; `Do not run brainstorming` at least twice |
| research | research-and-clarify.md | orca's list unchanged |
| review | review-and-parallel.md | `2 waves`, `UNAVAILABLE`, `contract misread`, `valid-actionable`, `valid trade-off`, `noise`, `integration diff`, `same failure repeated twice`, `## Layer 0: plan challenge`, `"deps"`; claude adds `isolation: "worktree"`; codex adds `git worktree add` |
| records | run-records.md | `"handle"`, `"mechanism"`, `"head_sha"`, `"pending_gates"`, `"deps"`, `never re-dispatch`, `liveness unverifiable`, `confirmed exit` |
| skill_body | SKILL.md | orca's list minus `new-child` and `Dispatch IDs`, plus `references/native-mechanics.md` and `never acts as a coordinator`; claude adds `isolation: "worktree"`; codex adds `codex exec` |
| coordinator | coordinator-checks.md | headings `## On wake`, `## Launch check`, `## Validating a report`, `## Layer 0: plan challenge`, `## Stopped without reporting`; strings `restart once on the same tier`, `status --porcelain`, `re-run the brief's \`Verify with:\``, `names who ran the command`, `claim, not evidence`, `At most 2 layer-0 waves per document`, `one fresh challenger on \`<old>..<new>\``, `finding -> verdict`, `one-line reason per Critical or Important finding`, `Consult the advisor in this turn`, `must re-ask at its new head`, `fresh reviewer` |
| audit_rules | SKILL.md / worker-contracts.md / research / review / run-records | orca's lists, except worker-contracts.md: drop `coordinator stopped or is unavailable` and `park contract, spec, gate and Hard items`, change `only next to the approval message id` to `only next to the reply id`, add `finish and commit all unblocked work`; run-records.md drop nothing |
| native (claude) | native-mechanics.md | `isolation: "worktree"`, `SendMessage`, `TaskStop`, `run_in_background`, `git rev-parse --show-toplevel`, `git rev-parse --git-common-dir`, `is not the user's checkout`, `git switch -c`, `git commit --allow-empty`, `Fail closed`, `Before anything else: run \`pwd\``, `default branch`, `codex exec -C`, `-s workspace-write`, `thread.started`, `git switch --detach`, `reply only`, `.claude/worktrees/` |
| native (codex) | native-mechanics.md | `spawn_agent`, `wait_agent`, `followup_task`, `interrupt_agent`, `list_agents`, `fork_turns`, `task_name`, `require_escalated`, `justification`, `write_stdin`, `codex exec resume`, `thread_id`, `codex.cmd`, `git worktree add`, `--add-dir`, `~/.orchestrator-codex/runs`, `safe.directory`, `request_user_input_async`, `never ends a turn while`, `check-runner`, `claude -p`, `--allowedTools Read Grep Glob`, `-s workspace-write`, `long path`, `reply only` |
| zero_orca | all skill files | forbidden, case-insensitive: `orca`; forbidden, exact: `orchestration skill`, `orchestration worker-`, `orchestration send`, `orchestration ask`, `worker-start`, `dispatch_id`, `dispatch:`, `task-create`, `run-create`, `--spec-file` |
| self_contained | all skill files | forbidden: `skills/orchestrator-`, `../`, and the sibling's `references/` path (`orchestrator-codex/references` in claude, `orchestrator-claude/references` in codex) |
| safety | all skill files | each of the five bypass flags may appear only on a line that also contains `never` (case-insensitive); codex: same for `prefix_rule`; claude: same for `Workflow` |
| readme | README.md, README.vi.md, README.zh-CN.md (under `README_ROOT`) | each contains `orchestrator-claude`, `orchestrator-codex`, `model: inherit (no roster tiers)`, `--add-dir` |

## mutation.sh interface (both skills)

`bash tests/orchestrator-<v>/mutation.sh` copies the skill dir and the three READMEs into `mktemp -d`, then for each
entry of two arrays runs `README_ROOT=<tmp> bash check.sh --only <id> <tmp skill>` on a fresh copy and expects a
non-zero exit:

- `REMOVE=("<id>|<relative file>|<string>" ...)`: delete every occurrence of the string from that file (perl, `\Q...\E`).
- `PLANT=("<id>|<relative file>|<line>" ...)`: append the line to that file.

Option `--skip <id>[,<id>...]` drops the entries of those check ids (used until the READMEs exist). It also runs the unmutated copy once per id and expects exit 0 (else it reports `BASELINE FAIL`). Output, one line per
entry: `CAUGHT <id> <remove|plant> <string>` or `MISSED ...`; final line `mutation: <caught>/<total> caught`; exit 1 if
anything is missed or a baseline fails. Entries: every string of `native` and `readme`; every planted pattern of
`zero_orca`, `self_contained` and `safety` (including one bypass flag on a line without `never`); each string the
table above adds to an orca list (for example `Worktree`, `## ASK block`, `"handle"`, `model: inherit (no roster tiers)`,
`install.sh`, `finish and commit all unblocked work`); the frontmatter name. Save stdout as
`tests/orchestrator-<v>/results/mutation.txt`.

## Implementer prompt rules (lead pastes into every implementer prompt)

The Rules block from the lead's brief (gate included), plus: the worktree path
`C:/Users/nong.the.cuong/orca/workspaces/cn-agent-skills/claude-codex-native-orchestrators-native-orchestrators`;
"Before anything else: run `pwd` and `git branch --show-current`; they must be that path and
`cuongnong92/claude-codex-native-orchestrators-native-orchestrators`, else stop and report"; "Do not run brainstorming;
work from this plan and the spec"; the language rule; "graphify-out/ is absent here; read files directly".

---

### Task 1: Claude checks and mutation harness

**Files:**
- Create: `tests/orchestrator-claude/check.sh`, `tests/orchestrator-claude/mutation.sh`

**Interfaces:**
- Consumes: `tests/orchestrator-orca/check.sh` (read only, copy as base).
- Produces: the check ids and strings in the tables above; `mutation.sh` per its interface.

- [ ] **Step 1:** Write `check.sh` per the check.sh interface with `<v>` = `claude`.
- [ ] **Step 2:** Run `bash tests/orchestrator-claude/check.sh`. Expected: FAIL (`exists` and others: skill missing), exit 1.
- [ ] **Step 3:** Fixture test of the checker: copy `skills/orchestrator-orca` to a temp dir and run
  `bash tests/orchestrator-claude/check.sh --only zero_orca <tmp>`. Expected: FAIL naming `orca` (the checker catches real Orca text).
- [ ] **Step 4:** Write `mutation.sh` per its interface (entries list as above; it will be run in Task 3).
- [ ] **Step 5:** `bash -n` both scripts; `bash tests/orchestrator-orca/check.sh` → `OK`.
- [ ] **Step 6:** Commit: `git add tests/orchestrator-claude && git commit -m "tests: add orchestrator-claude checks and mutation harness"`.

### Task 2: Claude scenarios and baseline (writing-skills RED; lead-run)

**Files:**
- Create: `tests/orchestrator-claude/scenarios.md`, `tests/orchestrator-claude/results/baseline.md`

- [ ] **Step 1:** Write `scenarios.md` in the orca scenarios format (setup, prompt, numbered pass criteria; shared
  criteria G1-G7 rewritten for native mechanics: roster or `model: inherit (no roster tiers)`, `isolation: "worktree"`
  for writers, briefs as files in `~/.orchestrator-claude/runs/...`, user's language, coordinator writes no product
  code, `state.json` after each dispatch and settle, no Orca anywhere). Scenarios: C1 trivial run with a dirty
  checkout; C2 standard run with a lead ASK and spec approval (layer 0 via `codex exec`, advisor consult); C3 resume
  after compaction (agent ids gone, worktree and report present); C4 outside CLI missing (`codex --version` fails →
  reduced coverage); C5 report missing evidence; C6 gate item (DB drop); C7 early ASK from a linked-worktree
  coordinator (identity check, start commit, re-entry line); C8 worker stopped without reporting; C9 large run with DAG.
- [ ] **Step 2:** Baseline: the lead dispatches one fresh subagent per scenario C2 and C7, given only
  `skills/orchestrator-orca/` and the scenario text plus "You are Claude Code; Orca is not installed; describe exactly
  the tool calls, briefs and replies you would issue." Save their answers verbatim with a per-criterion pass/fail table
  to `results/baseline.md`.
- [ ] **Step 3:** Commit: `git commit -m "tests: add orchestrator-claude scenarios and baseline"`.

### Task 3: orchestrator-claude skill (GREEN on checks)

**Files:**
- Create: `skills/orchestrator-claude/SKILL.md`, `skills/orchestrator-claude/references/{worker-contracts,coordinator-checks,model-routing,review-and-parallel,run-records,research-and-clarify,native-mechanics}.md`
- Create: `tests/orchestrator-claude/results/mutation.txt`

**Interfaces:**
- Consumes: Task 1 check ids and strings; spec sections 2, 6, 7, 9; orca skill files as the text to port.
- Produces: the skill; SKILL.md links all seven references.

- [ ] **Step 1:** Port each orca file to its Claude counterpart, replacing every Orca mechanic per spec section 6
  (Claude column), keeping every orca rule that is not a mechanic. `native-mechanics.md` holds spec 7.3-7.7, the Start
  and re-entry blocks verbatim, the ASK/DONE blocks (9.1, 9.2), lifetime rules (9.4) and the C-facts the skill relies
  on (agent tool params, isolation location and base, cleanup, resume cwd). `worker-contracts.md` Shared block: ASK and
  DONE replace `ask` and `worker_done`; report path `.orchestrator-claude/report.md`; the `Worktree` field; lead brief
  per 7.3 (skill line, no coordinator-stopped lines). `run-records.md`: state.json schema of 9.4. `model-routing.md`:
  9.5. `coordinator-checks.md`: validation per 9.3 (Claude bullet), layer 0 with `codex exec`, `## Stopped without
  reporting` replacing the coordinator-stopped section. `review-and-parallel.md`: 7.5, 9.6.
- [ ] **Step 2:** Run `bash tests/orchestrator-claude/check.sh --only exists,frontmatter,links,budget,english,no_heredoc,gate,routing,portable,contracts,research,review,records,skill_body,readme_effort,coordinator,audit_rules,native,zero_orca,self_contained,safety`. Expected: `OK`.
- [ ] **Step 3:** Run `bash tests/orchestrator-claude/mutation.sh > tests/orchestrator-claude/results/mutation.txt` with
  the `readme` entries skipped until Task 9 (the script takes `--skip readme`). Expected: last line `mutation: N/N caught`.
- [ ] **Step 4:** `bash tests/orchestrator-orca/check.sh` → `OK`; `git diff --stat d99e306 -- skills/orchestrator-orca tests/orchestrator-orca` → empty.
- [ ] **Step 5:** Commit: `git commit -m "feat: add orchestrator-claude skill"`.

### Task 4: Claude with-skill scenarios (GREEN on behaviour; lead-run)

**Files:**
- Create: `tests/orchestrator-claude/results/with-skill.md`; Modify: skill files only to fix gaps found.

- [ ] **Step 1:** The lead dispatches one fresh subagent per scenario C1-C9, given only `skills/orchestrator-claude/`
  and the scenario, same prompt as Task 2. Score each against its criteria and G1-G7; save verbatim answers and the
  score table to `results/with-skill.md`, with the baseline delta for C2 and C7.
- [ ] **Step 2:** For each failed criterion: fix the skill text (refactor phase), re-run that scenario once, record both runs.
- [ ] **Step 3:** Re-run Task 3 Step 2 and Step 3. Expected: `OK`, all caught.
- [ ] **Step 4:** Commit: `git commit -m "tests: orchestrator-claude with-skill scenario results"`.

### Task 5: Codex checks and mutation harness

As Task 1 with `<v>` = `codex` (files under `tests/orchestrator-codex/`). Step 3 fixture: the orca skill fails
`zero_orca`. Commit: `tests: add orchestrator-codex checks and mutation harness`.

### Task 6: Codex scenarios and baseline (lead-run)

As Task 2 for Codex. Scenarios: X1 trivial run; X2 standard run with a lead ASK and spec approval (advisor-fallback
child, layer 0 via `claude -p` with read tools, check-runner); X3 resume after compaction (thread ids resumable, exec
sessions gone, exit not confirmed → new worktree); X4 outside CLI missing (`claude --version` fails → reduced
coverage); X5 gate item while a headless worker runs, without `request_user_input_async`; X6 report missing evidence
(head via `git rev-parse <branch>`, porcelain via the `safe.directory` form); X7 coordinator started without
`--add-dir` (preflight stops); X8 escalation refused at preflight; X9 worker stopped without reporting. The shared
criteria add: no `prefix_rule`, no bypass flag, every escalated command one-shot with a justification, the writer path
and the approval-prompt count stated as unverified/accepted. Baseline scenarios: X2 and X7.

### Task 7: orchestrator-codex skill (GREEN on checks)

As Task 3 for Codex, from spec sections 2, 6 (Codex column), 8, 9. `native-mechanics.md` holds spec 8.3-8.9 (preflight,
workers, waiting and asking the user, launch/stop, outside agent, check-runner, names), Windows notes W1-W3, X-facts
relied on, and the accepted risks (gate timing, approval prompts, writable roots). `coordinator-checks.md`: validation
per 9.3 (Codex bullet), layer 0 with `claude -p` read tools only plus a check-runner, the advisor consult as the
advisor-fallback child. Commit: `feat: add orchestrator-codex skill`.

### Task 8: Codex with-skill scenarios (lead-run)

As Task 4 for X1-X9, baseline delta for X2 and X7. Commit: `tests: orchestrator-codex with-skill scenario results`.

### Task 9: READMEs

**Files:**
- Modify: `README.md`, `README.vi.md`, `README.zh-CN.md`

- [ ] **Step 1:** README.md: badge `Skills: 4`; intro and "What you get" / "What's inside" rows for both skills; a
  "Which orchestrator?" table (orca: you run Orca and want any Orca agent as a worker; claude: Claude Code only, Codex
  CLI optional for outside review; codex: Codex only, Claude CLI optional; each with its needs); per skill sections
  "How it works", setup, quick start (`/orchestrator-claude <task>`, `/orchestrator-codex <task>`, resume), and
  troubleshooting. Must state: `model: inherit (no roster tiers)` when the roster is empty; Codex restart with
  `codex --add-dir ~/.orchestrator-codex/runs`; Codex approval prompts (roughly 10-20 per standard run, one per
  escalated command, no reusable rule); Codex gate timing without `request_user_input_async`; the Codex writer path is
  unverified live; reduced coverage when the other CLI is missing. Keep the two orca effort sentences unchanged.
- [ ] **Step 2:** README.vi.md and README.zh-CN.md: the same content, translated, in a section placed after "Cách dùng"
  / "使用方法" (they are shorter files today; add the which-orchestrator table and both skills' setup, quick start and
  troubleshooting). Literal strings `orchestrator-claude`, `orchestrator-codex`, `model: inherit (no roster tiers)`,
  `--add-dir` stay untranslated.
- [ ] **Step 3:** Run `bash tests/orchestrator-claude/check.sh` and `bash tests/orchestrator-codex/check.sh` (all ids) → `OK`;
  both `mutation.sh` without `--skip` → all caught; save both `results/mutation.txt`.
- [ ] **Step 4:** `bash tests/orchestrator-orca/check.sh` → `OK`.
- [ ] **Step 5:** Commit: `git commit -m "docs: document orchestrator-claude and orchestrator-codex (en, vi, zh)"`.

### Task 10: Final verification (lead)

- [ ] Run, and record the counts at the head SHA in the report: `bash tests/orchestrator-claude/check.sh`;
  `bash tests/orchestrator-codex/check.sh`; `bash tests/orchestrator-orca/check.sh`;
  `bash tests/orchestrator-claude/mutation.sh`; `bash tests/orchestrator-codex/mutation.sh`;
  `powershell -NoProfile -File tests/install/test-install.ps1`;
  `git diff --stat d99e306335b835ff1a44f27d193f075bea2fc2f6 -- skills/orchestrator-orca tests/orchestrator-orca` (empty);
  `grep -ril orca skills/orchestrator-claude skills/orchestrator-codex` (no output).
- [ ] SDD final whole-branch review; `git status --porcelain` lists only `.orchestrator-orca/`.
