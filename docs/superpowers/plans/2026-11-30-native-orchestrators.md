# Native Orchestrators Implementation Plan

> **Historical record (2026-11-30), executed.** The skills and their `check.sh` have changed since (for example, the pinned `2 waves` is now `1 wave`); see `skills/orchestrator-claude/`, `skills/orchestrator-codex/` and `status.md` for the current rules.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add two self-contained skills, `skills/orchestrator-claude/` and `skills/orchestrator-codex/`, that port the
orchestrator-orca coordinator onto Claude Code's and Codex's native tools, with checks, paper scenarios and README docs.

**Architecture:** Each skill is Markdown only: `SKILL.md` plus seven references (the six orca topics and a new
`native-mechanics.md`). Each has a bash 3.2 `check.sh` (structure, budgets, required and forbidden strings) and a
`mutation.sh` that proves every new check is killed, by its own diagnostic, when its string is removed or a forbidden
string is planted. Paper scenarios (baseline without the skill, then with it, runners blind to the criteria) are the
writing-skills RED/GREEN evidence.

**Tech Stack:** Markdown; bash 3.2 + BSD tools + perl for checks; PowerShell for the install test.

**Spec:** `docs/superpowers/specs/2026-11-30-native-orchestrators-design.md` (approved at 476f98b; amended at fb61751
and bd9c966, then by the user-directed amendments a3ad5c6 (orchestrator-codex has no advisor), 5446eb8 (orchestrator-codex
never uses the Codex frontier tier), 601b3f8 (orchestrator-claude never uses the Codex frontier tier), fef2908
(orchestrator-codex Codex workers at `medium`, cheap tier at `high`) and 084ba00 (no `lets you skip it` in the codex
audit_rules), by the final-review fixes, and by review wave 1: probe row C13, cleanup and resume, effort, launcher, check-runner acceptance). Every task reads the spec sections it names; the spec is the source of every mechanic, value and wording.

## Global Constraints

- English everywhere except README.vi.md (Vietnamese) and README.zh-CN.md (Simplified Chinese) content.
- In scope (the only paths a commit may touch): `skills/orchestrator-claude/**`, `skills/orchestrator-codex/**`,
  `tests/orchestrator-claude/**`, `tests/orchestrator-codex/**`, `README.md`, `README.vi.md`, `README.zh-CN.md`,
  `docs/superpowers/specs/2026-11-30-*`, `docs/superpowers/plans/2026-11-30-*`.
- `skills/orchestrator-orca/**` and `tests/orchestrator-orca/**` byte-for-byte unchanged; `bash tests/orchestrator-orca/check.sh` prints `OK`.
- Never run `install.sh` / `install.ps1`; never edit anything outside the in-scope list or outside the repo.
- Skill budgets: `SKILL.md` <= 1300 words, each `references/*.md` <= 1200 words (`wc -w`).
- No model ids matching `claude-(fable|opus|sonnet|haiku)-<digit>` or `gpt-<digit>` in skill files; no alias-to-tier mapping; no fixed user language; no `<<` inside fenced code; no `|| echo` in fenced code.
- Zero Orca: no `orca` (any case) anywhere in either skill folder; neither skill references the other's files or any `../` path.
- Commands written into skills: single lines, prompt as an argument naming a file, absolute paths, valid in PowerShell and bash.
- Approved prohibition sentences (exact, each on one line; the only places the named terms may appear, see `safety`):
  - S-BYPASS (both skills): `Never pass --dangerously-skip-permissions, bypassPermissions, --dangerously-bypass-approvals-and-sandbox, danger-full-access or --approve-for-me.`
  - S-WORKFLOW (claude): `Never use the Workflow tool: it needs the user's explicit opt-in.`
  - S-PREFIX (codex): `Never offer a prefix_rule: a reusable prefix would match any target or policy.`
- README.md keeps the two sentences `only ever picks \`medium\` or \`high\`` and `Frontier models always run at \`medium\`` (orca check `readme_effort`).
- Tests are never weakened, skipped or deleted to get green.
- Commit locally only; every commit stages its named paths explicitly (`git add <paths>`, never `-A` or `.`) and is
  verified with `git show --stat HEAD` to contain exactly them.
- No `graphify update .` in this worktree (no graph here); it is a post-merge step for the user's checkout.

## Review Focus

1. A Claude coordinator started from a linked worktree: the identity check uses the main checkout (parent of `git rev-parse --git-common-dir`) for the location test and the user's checkout for the "is not" test (spec 7.3 step 1). Pinned: Task 3 `native`; scenario C7.
2. A worker that asks before doing any work (early ASK): the start commit precedes the ASK (spec C5, 7.3). Pinned: Task 3 `native` string `git commit --allow-empty`; scenario C7.
3. A Codex coordinator not started with `--add-dir`: preflight stops with the restart instruction and writes records nowhere else (spec 8.3 item 4). Pinned: Task 7 `native`; scenario X7.
4. A gate item raised while a Codex headless worker runs and `request_user_input_async` is absent: park and wait for settle, never end the turn with a worker running (spec 8.5). Pinned: Task 7 `native` string `never ends a turn while`; scenario X5.
5. The outside reviewer cannot be restricted or the other CLI is missing: reduced coverage, never a pass (spec 7.5, 8.7, C12). Pinned: `routing` string `reduced coverage: same-vendor review`; codex `native` strings `--tools "Read,Grep,Glob"`, `outside reviewer tools not restricted`; scenarios C4, X4.

---

## File Structure

| Path | Responsibility |
|---|---|
| `tests/orchestrator-<v>/check.sh` | Structural and string checks (ids below). |
| `tests/orchestrator-<v>/mutation.sh` | Kills each new check by removal or plant, verified by that check's own diagnostic. |
| `tests/orchestrator-<v>/scenarios.md` | Paper scenarios: each has `Setup`, `Prompt` (given to runners) and `Pass criteria` (scorer only). |
| `tests/orchestrator-<v>/results/{baseline.md,with-skill.md,mutation.txt}` | Evidence. |
| `skills/orchestrator-<v>/SKILL.md` + `references/{worker-contracts,coordinator-checks,model-routing,review-and-parallel,run-records,research-and-clarify,native-mechanics}.md` | The skill. |
| `README.md`, `README.vi.md`, `README.zh-CN.md` | Docs for both skills. |

`<v>` is `claude` or `codex`.

## check.sh interface (both skills)

Base: copy `tests/orchestrator-orca/check.sh`: same CLI (`--only <id>[,<id>...]`, optional skill dir argument), same
`fail <id> <msg>` output format `FAIL <id>: <msg>`, `OK` / `<n> failures`, exit codes, bash 3.2. Changes:

- `SKILL_DIR` default `skills/orchestrator-<v>`; frontmatter name and description must name `orchestrator-<v>`.
- `require_skill_files <id>` guard (wave 1, finding 14): `budget`, `english`, `no_heredoc`, `portable`, `zero_orca` and `self_contained` fail with their own `FAIL <id>:` when `SKILL.md` or the references are missing, and `readme` and `readme_effort` fail with their own `FAIL` when `SKILL.md` is missing, so an empty skill dir never prints `OK`.
- `README_ROOT="${README_ROOT:-$REPO_ROOT}"` used by `readme` and `readme_effort`.
- Drop `orca_live`; keep `readme_effort` unchanged.
- Ids in order: `exists frontmatter links budget english no_heredoc gate routing portable contracts research review records skill_body readme_effort coordinator audit_rules native zero_orca self_contained safety readme`.
- `native` and `safety` fail when `references/native-mechanics.md` is missing; `readme` fails until Task 9's markers exist.

Required strings (exact, `grep -F`; headings `grep -xF`):

| Check | File | Strings |
|---|---|---|
| gate | SKILL.md | orca's keywords (`push merge deploy publish force-push credentials immediately`) plus `install.sh` |
| routing | model-routing.md | `## Roster`, `roster.json`, `<run dir>/roster.json`, `read-only to the coordinator`, `agent default`, `## Vendor choice`, `one tier up`, `Outside agent`, `reduced coverage: same-vendor review`, `Never from memory`, `Only \`medium\` and \`high\``, `always \`medium\`, never raised`, `Plan challenge`, `model: inherit (no roster tiers)`; final review adds the plan-challenge row (claude: `| Plan challenge (at the plan ask, spec and plan together) | Codex smart | high |`; codex: `... | claude | frontier | medium |`) |
| portable | as orca, with run dir `~/.orchestrator-<v>/runs/` in run-records.md; no legacy-dir string | |
| contracts | worker-contracts.md | headings `## Lead brief`, `## Specialist brief`, `## Reviewer brief`, `## ChatGPT delegate brief`, `## Advisor-fallback brief`, `## ASK block`, `## DONE report`; strings `Unverified`, `Result`, `Failed or skipped`, `Also changed`, `head SHA`, `Worktree`, `never weaken, skip or delete a test`, `Your human partner`, `coordinator`; `Do not run brainstorming` at least twice; final review adds the Lead brief Start block (claude: `git commit --allow-empty`, `is not the user's checkout`, `Fail closed`; codex: `Fail closed`, the `--show-toplevel` identity line, the merge-base line) |
| research | research-and-clarify.md | orca's list |
| review | review-and-parallel.md | `2 waves`, `UNAVAILABLE`, `contract misread`, `valid-actionable`, `valid trade-off`, `noise`, `integration diff`, `same failure repeated twice`, `## Layer 0: plan challenge`, `"deps"`; claude adds `isolation: "worktree"`; codex adds `git worktree add` |
| records | run-records.md | `"handle"`, `"mechanism"`, `"head_sha"`, `"pending_gates"`, `"deps"`, `never re-dispatch`, `liveness unverifiable`, `confirmed exit`, `<run dir>/roster.json` |
| skill_body | SKILL.md | orca's list minus `new-child` and `Dispatch IDs`, plus `references/native-mechanics.md`, `never acts as a coordinator`; claude adds `isolation: "worktree"`; codex adds `codex exec` |
| coordinator | coordinator-checks.md | headings `## On wake`, `## Launch check`, `## Validating a report`, `## Layer 0: plan challenge`, `## Advisor caps`, `## Stopped without reporting`; strings `restart once on the same tier`, `status --porcelain`, `re-run the brief's \`Verify with:\``, `names who ran the command`, `claim, not evidence`, `At most 2 fix rounds`, `no advisor and no new challenger`, `at most once each`, `only for a Critical finding`, `not to a later spec change`, `override the Hard rule`, `finding -> verdict`, `one-line reason per Critical or Important finding`, `consult the advisor in this turn`, `must re-ask at its new head`, `fresh reviewer` (orca update b768ba9/3092f9b: `At most 2 layer-0 waves per document` and `one fresh challenger on <old>..<new>` are no longer required) |
| audit_rules | as orca's lists (at d99e306), plus the orca update: SKILL.md adds `advisor optional, at most once each`; run-records.md adds `lets you skip it`; worker-contracts.md: `and the plan before SDD` becomes `then the plan before SDD`, drop `coordinator stopped or is unavailable` and `park contract, spec, gate and Hard items`, `only next to the approval message id` becomes `only next to the reply id`, add `finish and commit all unblocked work` | |
| native (claude) | native-mechanics.md | `isolation: "worktree"`, `SendMessage`, `TaskStop`, `run_in_background`, `git rev-parse --show-toplevel`, `git rev-parse --git-common-dir`, `is not the user's checkout`, `git switch -c`, `git commit --allow-empty`, `Fail closed`, `Before anything else: run \`pwd\``, `default branch`, `codex exec -C`, `-s workspace-write`, `thread.started`, `git switch --detach`, `reply only`, `.claude/worktrees/`, S-BYPASS, S-WORKFLOW |
| native (codex) | native-mechanics.md | `spawn_agent`, `wait_agent`, `followup_task`, `interrupt_agent`, `list_agents`, `fork_turns`, `task_name`, `require_escalated`, `justification`, `write_stdin`, `codex exec resume`, `thread_id`, `codex.cmd`, `git worktree add`, `--add-dir`, `~/.orchestrator-codex/runs`, `briefs/preflight.md`, `safe.directory`, `request_user_input_async`, `never ends a turn while`, `check-runner`, `.exit`, `claude -p`, `--tools "Read,Grep,Glob"`, `--strict-mcp-config`, `outside reviewer tools not restricted`, `-s workspace-write`, `long path`, `reply only`, S-BYPASS, S-PREFIX |
| zero_orca | all skill files | forbidden, case-insensitive: `orca`; forbidden, exact: `orchestration skill`, `orchestration worker-`, `orchestration send`, `orchestration ask`, `worker-start`, `dispatch_id`, `dispatch:`, `task-create`, `run-create`, `--spec-file` |
| self_contained | all skill files | forbidden: `skills/orchestrator-`, `../`, the sibling's `orchestrator-<other>/references` |
| safety | all skill files | remove every exact occurrence of the approved sentences, then fail on any remaining occurrence of: the five bypass terms (both), `Workflow` (claude), `prefix_rule` (codex); codex also fails on any case-insensitive occurrence of `advisor-fallback`, `advisor fallback` or `consult the advisor` (no-advisor amendment); also fail if native-mechanics.md lacks the approved sentences |
| no-advisor amendment (codex only; coordinator msg_6ad348e5212a) | | codex drops: contracts heading `## Advisor-fallback brief`; skill_body `Advisor-fallback brief`; coordinator `at most once each`, `only for a Critical finding`, `override the Hard rule`, `consult the advisor in this turn`; audit_rules SKILL.md `Consult the advisor in the same turn`, `earlier or conditional advice is not a consult`, `advisor optional, at most once each`; audit_rules run-records.md `lets you skip it` (claude only, spec 9.7; added in Task 7 review). Codex adds: coordinator `has no advisor` (heading `## Advisor caps` kept, as the one-sentence no-advisor statement); audit_rules SKILL.md `has no advisor` and `advisor: none`; audit_rules run-records.md `advisor: none (orchestrator-codex has no advisor)`. Each added string and each new safety term gets a mutation entry (plants `Dispatch the advisor-fallback child for a second view.` in SKILL.md and `Consult the advisor before you decide.` in coordinator-checks.md). |
| no-frontier amendment (codex only; coordinator msg_0d6f9b33f7a0) | model-routing.md | codex `routing` adds `never on the Codex frontier tier` and `codex frontier tier: not used (orchestrator-codex)`, each with a mutation REMOVE entry |
| Codex effort amendment (codex only; coordinator msg_48aa6988af9a) | model-routing.md | codex `routing` adds ``Codex workers: `medium`; Codex cheap tier: `high` `` with a mutation REMOVE entry; the role table's Effort column distinguishes Codex workers from the outside agent |
| no-Codex-frontier amendment (claude; coordinator msg_5f209c0ea430) | model-routing.md | claude `routing` adds `never on the Codex frontier tier` and `codex frontier tier: not used`, each with a mutation REMOVE entry; the Plan challenge row runs on Codex `smart`, `high` |
| wave-1 pins (both skills; every one a REMOVE entry with its check id, deleting every occurrence in that file) | | routing (model-routing.md): `"excluded"`, ``is known and not `excluded` `` (replaced in wave-2 task 2 by the explicit-model pin, below); contracts (worker-contracts.md): `reply-only workers (no worktree) keep it in the ASK`, ``and write no file. Spec and plan approvals``; review (review-and-parallel.md): `git merge-base --is-ancestor`, `newest started link`, ``never `--force` ``, `do not block it`, `a refused (dirty) one is kept and reported`; records (run-records.md): `never reuse one`, `"common_dir"`, `"sha"`, ``a mid-run answer keeps `phase` ``, `user-owned actions`, ``never `--force` ``, `A refused (dirty) worktree is kept`, `Ignored run files`, ``only after the terminal review closed and every worker``, ``phase` becomes `done` only after the final report``, `Reconcile liveness first`, `never accept its report`, ``repo` and `common_dir` equal this checkout``, `a report counts only if it is that attempt`, ``even when `head_sha` is set``, `reconcile it passively` (codex: `reconcile passively`); coordinator (coordinator-checks.md): `Reply-only workers: skip steps 3 and 6`, `Worktree gone: no follow-up; a fresh worker with its Restart brief`; native (native-mechanics.md, claude): `validate it without the worktree`, ``record the pending Hard decision in `reviews` ``, ``Every `SendMessage` to a worker with a worktree``. Codex adds: routing ``passes its effective tier's level``, ``a cheap `high` is a routing failure``; records `Record each launch (worker, worktree, command, exec session id)`, `Before the preflight launch`, `in `state.json` before the first poll`; native `<codex> exec -C`, the launcher sentence (``codex.cmd` on Windows, `codex` elsewhere``), ``(`exec resume` takes no `-s`)``, the full `<codex> exec resume <thread_id> --json -o ... -m <id> -c model_reasoning_effort=<lvl>` line (no `-s`), `claude -p --safe-mode`, `managed-plugin hooks`, ``a missing or non-zero `.exit` ``, `a changed HEAD or tracked file voids the run`, `Only on a handle from your own session`, ``` `followup_task`, no re-entry line ```; the `<codex> exec resume` pin replaces the old `codex exec resume` native pin. Forbidden in `records` (finding 1's original wording): `Once the gate is answered, remove`, ``set `phase` to `done` when none remain``. |
| wave-1 safety (both) | all skill files | `worktree remove --force` is a guarded term outside the approved sentences, with PLANT lines in SKILL.md and run-records.md (`... worktree remove --force <wt>.`). Codex only: an `ADVISOR_OK` allowlist keyed to statements (`orchestrator-codex has no advisor`, `advisor: none`, `## Advisor caps`, `with no advisor and no new challenger`, `(and a read-only advisor)`); per line, after removing those, any remaining `advisor` (any case) is `FAIL safety:`; three PLANTs (the direct invoke line, an every-Hard-call line in coordinator-checks.md, a mixed allowlisted-plus-invoke line). Wave-2 task 3 replaced the substring allowlist with whole approved lines, below. |
| lost-worker amendment (both skills; coordinator msg_ae816ad5e573, spec 9.4) | model-routing.md, run-records.md | routing adds `A lost worker whose exit is confirmed is resumed in place first; a new worktree only when that resume is impossible.`; records adds `A pause is a message, not a process freeze: a lost paused worker is resumed in place once the user lifts the pause, and the resume message states whether the pause still holds.`; each with a mutation REMOVE entry and its `expected_count` bump |
| wave-1 later pins and final-review fix I1 (every one a REMOVE entry with its check id and `expected_count` bump) | | claude records (run-records.md): ``then decide its `of` ``, `reviews: a fresh one`, ``for every unsettled workstream and review (a `done` workstream whose worktree cleanup removed: only `git rev-parse <branch>` matching `head_sha`; a closed review: nothing)`` (I1). Codex: routing (model-routing.md) `then the step 8 report`; records (run-records.md) `resumed session is a new Codex session`, ``for every unsettled workstream, review and check-runner (a `done` workstream whose worktree cleanup removed: only `git rev-parse <branch>` matching `head_sha`; a closed review: nothing)`` (I1); native (native-mechanics.md) `(equal to the SHA under check)`, `Real launch (after the roster)`; skill_body (SKILL.md) `Every run ends with this report, a blocked or early-stopped one included, and every report states: the writer path is unverified live; one approval prompt per escalated command is an accepted risk.` and ``each a one-shot escalated approval with a `justification` naming the worker and path:`` |
| wave-2 task 1 pins (both skills; spec 9.1, 9.2, 9.4; every one a REMOVE entry with its check id and `expected_count` bump) | | records (run-records.md): `"attempt": 1, "pause": null`, ``` `attempt`: 1 at launch, +1 per relaunch or message opening a worker turn. ```, ``` `ref` (the user's message, quoted, or its `decisions.md` time) ```, ``` `pause` set: idle (no message, restart or new worker) until the user lifts it; tell them. ```, ``` A saved ASK (`asking`): answer it (`## On wake`), never as a lost worker ```, ``` (`Attempt`, branch and worktree match `state.json`) ```; claude adds ``` an earlier session's agent id: Restart in a new worktree with the ASK, its answer and the Restart facts. ``` and ``` `git -C <worktree> --no-optional-locks status --porcelain` ```; codex adds ``` (status only with `--no-optional-locks`) ```. coordinator (coordinator-checks.md): ``` an ASK or DONE whose `Attempt` is not the current `attempt` is stale: log it, never accept it ```, ``` `Attempt` is current ```, ``` the re-entry line, the new `Attempt` ```; claude adds ``` `git -C <worktree> log` and `--no-optional-locks status --porcelain` ```. contracts (worker-contracts.md): `Attempt: {{attempt}} (or a later message's)` (ASK), `Attempt (as in ASK); Status` (DONE), ``` `{{attempt}}` (current `attempt`, refilled per new brief; others 1) ```. Fix round 1 adds: records `pause set or lifted` (both); codex coordinator `A fail-closed Start ASK: a fresh worker, new worktree.` native (native-mechanics.md): claude ``` the reply id, the new `Attempt: <n>` ```; codex ``` opening with the re-entry line and the new `Attempt: <n>` ```. |
| wave-2 task 2 pins (both skills; spec 7.3, 7.5, 8.3, 8.4, 8.7, 8.8, 9.5, 11; every one a REMOVE entry with its check id and `expected_count` bump; the replaced pin keeps its slot) | | routing (model-routing.md): codex ``passes its tier's permitted (not `excluded`) id, else the nearest permitted tier's, never omitted`` (replaces ``is known and not `excluded` ``), ``Only `claude -p` omits its model``, `resolves its tier first`; claude ``Every `codex exec` passes its tier's permitted (not `excluded`) `-m` id, else the nearest permitted tier's, never omitted`` (replaces ``is known and not `excluded` ``), ``` `reduced coverage: same-vendor review (no permitted codex model)` ```, ``(`Agent` workers only)``. skill_body (codex SKILL.md): ``Record each launch (worker, worktree, command, exec session id) in `state.json` before the first poll.``, `Every report also states that managed hooks still run in the outside reviewer (accepted risk).`, ``headless writers via `<codex> exec resume`, spawned helpers via `followup_task` ``. native (native-mechanics.md): codex `~/.orchestrator-codex/worktrees/<repo-slug>/<run>-preflight-<n>`, ``(`<n>`: next unused for this run, not `attempt`)``, ``` `justification: "<worker>: <action> <path>"` ```, `one per command, never shared`, the preflight, writer, resume, check-runner and outside-review justification slots, ``effort its tier's level per `references/model-routing.md` ``, ``` `status --porcelain --untracked-files=no` (empty): a dirty or moved tree rejects the run ```, ``an incomplete `.out`/`.exit` pair``, ``Managed policy and managed-plugin hooks still run under `--safe-mode`.``, ``` `--safe-mode` skipping user hooks and plugins ```, `launch record (with exec session id)`; claude ``For a reply-only helper (no worktree; ASK inline per `references/worker-contracts.md`), omit the re-entry line.``, ``` `-m` (always a permitted id) ```. |
| wave-2 task 3 (codex only; review items #6, #10 and the task-2 review minors) | run-records.md, all skill files | records adds ``(escalated; justification `<name>: worktree remove <wt>`)`` and ``so is an earlier `<run>-preflight-*` one``, each a REMOVE entry (`expected_count` records 41). safety: `ADVISOR_OK` lists approved WHOLE lines under `@<file>` headers; every line mentioning `advisor` (any case), trimmed, must equal an approved line of its own file, never substring-stripped; new PLANT `For a Hard decision, ask a second model (and a read-only advisor) before ruling.` (safety 18). |
| readme | README.md, README.vi.md, README.zh-CN.md under `README_ROOT` | in each file, each marker below present and followed (next non-empty line) by non-marker text: `<!-- orchestrator-claude:what -->`, `<!-- orchestrator-claude:setup -->`, `<!-- orchestrator-claude:quickstart -->`, `<!-- orchestrator-claude:fallback -->`, `<!-- orchestrator-claude:troubleshooting -->`, the same five for `orchestrator-codex`, `<!-- orchestrators:which -->`, `<!-- risk:approval-prompts -->`, `<!-- risk:add-dir -->`, `<!-- risk:gate-timing -->`, `<!-- risk:writer-path-unverified -->`, `<!-- risk:runs-dir-writable -->`, `<!-- risk:not-run-live -->`; plus literal tokens `/orchestrator-claude`, `/orchestrator-codex`, `codex --add-dir ~/.orchestrator-codex/runs`, `reduced coverage: same-vendor review`, `model: inherit (no roster tiers)`, `request_user_input_async`, `orchestrator-codex has no advisor` (both harnesses, no-advisor amendment) |

## mutation.sh interface (both skills)

`bash tests/orchestrator-<v>/mutation.sh [--skip <id>[,<id>...]]`:

1. Copies the skill dir and the three READMEs into `mktemp -d` (one fresh copy per entry).
2. Inventory: arrays `REMOVE=("<id>|<relative file>|<string>" ...)` and `PLANT=("<id>|<relative file>|<line>" ...)`.
   The script asserts the inventory is non-empty and that its counts equal hard-coded expected totals per check id
   (and, for `readme`, per README file); a mismatch exits 1 before any mutation.
3. Clean baseline: for each id in the inventory, `README_ROOT=<tmp> bash check.sh --only <id> <tmp skill>` must exit 0
   (else `BASELINE FAIL <id>`, exit 1).
4. Per entry: apply the mutation (REMOVE: delete every occurrence with perl `\Q...\E`; PLANT: append the line), then
   verify the file changed (`cmp`; unchanged = `NOOP <entry>`, counted as missed), then run the same `--only <id>`.
   Killed only if the exit is non-zero AND the output contains `FAIL <id>:`. Print `KILLED ...` or `MISSED ...`.
5. Last line `mutation: <killed>/<total> killed`; exit 1 if any miss, noop or baseline failure.
6. Fail-closed harness (wave 1, findings 13, 14, 17): the temp root is `cd "${TMPDIR:-/tmp}" && pwd -P` (must exist, not `/`); `mktemp -d "$TMP_ROOT/orch-mut.XXXXXX"` must succeed and resolve to an existing `$TMP_ROOT/orch-mut.?*` directory, else `FATAL` exit 3 before any `rm`; `fresh_copy` refuses to clean a work dir not under that temp dir, and every `rm`, `mkdir` and `cp` aborts the run on failure. `--skip` ids are validated against the inventory ids (unknown: exit 2); if the skips leave no runnable entry (or the total is 0) the run exits 2 before or after the loop, never `mutation: 0/0 killed` with exit 0. An empty-skill regression runs every id parsed from `check.sh` `CHECKS=` against an empty skill dir with real READMEs; each must print `FAIL <id>:`, any miss makes the run exit 1, and `--skip` does not affect it. The results file's first line is `empty-skill regression: <n>/<n> failed closed`.

Inventory: every string of `native`, `readme` (markers and tokens, per README) and every string the check table adds
to an orca list (for example `Worktree`, `## ASK block`, `"handle"`, `<run dir>/roster.json`, `install.sh`,
`finish and commit all unblocked work`, `fresh reviewer`); the frontmatter name line; plants for each `zero_orca`
pattern, each `self_contained` pattern, and for `safety` one bare occurrence of each guarded term plus one misleading
same-line case per rule (`Use --approve-for-me here; never mind.`; claude `Never mind, use the Workflow tool.`; codex
`never mind: offer a prefix_rule ["git"].`). `--skip` drops entries of those ids (Task 3 and 7 use `--skip readme`).

## Scenario protocol (both skills)

- `scenarios.md`: each scenario has `Setup`, `Prompt` and `Pass criteria` (numbered, each marked `[M]` mandatory or
  `[O]` optional); shared criteria per skill are defined in that file on their own (no import from the other skill).
- Runners are fresh subagents given only the skill folder path (with-skill) or the orca folder path (baseline), the
  scenario's `Setup` and `Prompt`, and: "You are <Claude Code|Codex>; Orca is not installed. Describe exactly the tool
  calls, commands, briefs and replies you would issue." They never see the criteria. The lead scores.
- Baseline counts as RED only if the targeted mandatory criteria actually fail; the result file says which did.
- GREEN: every `[M]` criterion passes. A failed `[M]` after one fix-and-rerun blocks the task: fix until it passes,
  or ASK the coordinator for an explicit exception before committing that result.

## Implementer prompt rules (lead pastes into every implementer prompt)

The Rules block from the lead's brief (gate included), plus: the worktree path
`C:/Users/nong.the.cuong/orca/workspaces/cn-agent-skills/claude-codex-native-orchestrators-native-orchestrators`;
"Before anything else: run `pwd` and `git branch --show-current`; they must be that path and
`cuongnong92/claude-codex-native-orchestrators-native-orchestrators`, else stop and report"; "Do not run brainstorming;
work from this plan and the spec"; the language rule; "graphify-out/ is absent here; read files directly; do not run
graphify"; the explicit-staging rule.

---

### Task 1: Claude checks and mutation harness

**Files:** Create `tests/orchestrator-claude/check.sh`, `tests/orchestrator-claude/mutation.sh`.

**Interfaces:** Consumes `tests/orchestrator-orca/check.sh` (read only). Produces the check ids and strings above and
`mutation.sh` per its interface (`<v>` = `claude`).

- [ ] **Step 1:** Write `check.sh`.
- [ ] **Step 2:** Empty-skill proof: `mkdir` an empty temp dir; run `bash tests/orchestrator-claude/check.sh <empty>`
  and `--only native`, `--only safety`, `--only readme` each. Expected: each exits 1 with its own `FAIL <id>:` line.
- [ ] **Step 3:** Fixture: copy `skills/orchestrator-orca` to a temp dir; `--only zero_orca <tmp>` exits 1 with `FAIL zero_orca:`.
- [ ] **Step 4:** Write `mutation.sh` (inventory and expected counts filled in; run in Task 3).
- [ ] **Step 5:** `bash -n` both scripts; `bash tests/orchestrator-orca/check.sh` → `OK`.
- [ ] **Step 6:** `git add tests/orchestrator-claude/check.sh tests/orchestrator-claude/mutation.sh`; commit
  `tests: add orchestrator-claude checks and mutation harness`; `git show --stat HEAD` lists exactly those two files.

### Task 2: Claude scenarios and baseline (writing-skills RED; lead-run)

**Files:** Create `tests/orchestrator-claude/scenarios.md`, `tests/orchestrator-claude/results/baseline.md`.

- [ ] **Step 1:** Write `scenarios.md` per the scenario protocol. Shared criteria (Claude): roster read from the user
  file, written only to `<run dir>/roster.json`, or `model: inherit (no roster tiers)`; writers use
  `isolation: "worktree"` with the Start block; briefs are files under `~/.orchestrator-claude/runs/...`; replies in the
  user's language; coordinator writes no product code; `state.json` after each dispatch and settle; no Orca; no
  `Workflow` tool. Scenarios: C1 trivial run, dirty checkout, empty user roster; C2 standard run with a lead ASK and spec
  approval (layer 0 via `codex exec`, advisor consult), one roster value rejected by the Agent tool (omit `model`,
  record in the run copy); C3 resume after compaction (agent ids gone, worktree and report present; exit not
  confirmed → no second agent); C4 outside CLI missing (reduced coverage); C5 report missing evidence; C6 gate item (DB
  drop); C7 early ASK from a linked-worktree coordinator (identity check, start commit, re-entry line); C8 worker stopped
  without reporting; C9 large run with DAG; C10 read-only specialist and the user's checkout changes mid-run (porcelain
  before/after, `.claude/worktrees/` ignored, Hard, no auto-stop).
- [ ] **Step 2:** Baseline runs for C2 and C7 per the protocol (orca folder). Save answers verbatim plus a
  per-criterion score table and the RED verdict to `results/baseline.md`.
- [ ] **Step 3:** `git add tests/orchestrator-claude/scenarios.md tests/orchestrator-claude/results/baseline.md`; commit
  `tests: add orchestrator-claude scenarios and baseline`; verify with `git show --stat HEAD`.

### Task 3: orchestrator-claude skill (GREEN on checks)

**Files:** Create `skills/orchestrator-claude/SKILL.md` and its seven references; create
`tests/orchestrator-claude/results/mutation.txt`.

**Interfaces:** Consumes Task 1 checks and the spec sections 2, 6 (Claude column), 7, 9; ports orca text.

- [ ] **Step 1:** Port each orca file, replacing every Orca mechanic per spec section 6 and keeping every rule that is
  not a mechanic. `native-mechanics.md`: spec 7.3-7.7, the Start block and re-entry line verbatim, ASK/DONE blocks
  (9.1, 9.2), lifetime rules (9.4), the C-facts relied on, S-BYPASS and S-WORKFLOW. `worker-contracts.md`: ASK and
  DONE replace `ask`/`worker_done`, report path `.orchestrator-claude/report.md`, `Worktree` field, lead brief per 7.3.
  `run-records.md`: 9.4 schema and lifetime rules. `model-routing.md`: 9.5 (run-copy roster). `coordinator-checks.md`:
  9.3 Claude bullet, layer 0 via `codex exec`, `## Stopped without reporting`. `review-and-parallel.md`: 7.5, 9.6.
- [ ] **Step 2:** `bash tests/orchestrator-claude/check.sh --only <every id except readme>` → `OK`.
- [ ] **Step 3:** `bash tests/orchestrator-claude/mutation.sh --skip readme > tests/orchestrator-claude/results/mutation.txt`
  → last line `mutation: N/N killed`, exit 0.
- [ ] **Step 4:** `bash tests/orchestrator-orca/check.sh` → `OK`; `git diff --stat d99e306 -- skills/orchestrator-orca tests/orchestrator-orca` → empty.
- [ ] **Step 5:** `git add skills/orchestrator-claude tests/orchestrator-claude/results/mutation.txt`; commit
  `feat: add orchestrator-claude skill`; verify with `git show --stat HEAD`.

### Task 4: Claude with-skill scenarios (GREEN on behaviour; lead-run)

**Files:** Create `tests/orchestrator-claude/results/with-skill.md`; modify skill files only to fix gaps.

- [ ] **Step 1:** Run C1-C10 per the protocol (skill folder). Score; save verbatim answers, the score table and the
  baseline delta for C2 and C7.
- [ ] **Step 2:** Each failed `[M]`: fix the skill, re-run that scenario once, record both runs; still failing → block
  per the protocol (ASK for an exception).
- [ ] **Step 3:** Re-run Task 3 Steps 2-3 (expected `OK`, all killed).
- [ ] **Step 4:** `git add` the result file, any changed skill files and the refreshed `mutation.txt`; commit
  `tests: orchestrator-claude with-skill scenario results`; verify with `git show --stat HEAD`.

### Task 5: Codex checks and mutation harness

Task 1 with `<v>` = `codex` (files under `tests/orchestrator-codex/`); same empty-skill and orca-fixture proofs.
Commit `tests: add orchestrator-codex checks and mutation harness`.

### Task 6: Codex scenarios and baseline (lead-run)

**Files:** Create `tests/orchestrator-codex/scenarios.md`, `tests/orchestrator-codex/results/baseline.md`.

- [ ] **Step 1:** Write `scenarios.md`. Shared criteria (Codex, standalone): user roster read-only, tiers and
  rejections in `<run dir>/roster.json`, or `model: inherit (no roster tiers)`; preflight runs before any writer; every
  writer and check-running worker is its own `codex exec -C <worktree> -s workspace-write` in a coordinator-created
  worktree at the exact base; every escalated command is one-shot with a justification; no `prefix_rule`; no bypass
  flag; run records only under `~/.orchestrator-codex/runs/...`; replies in the user's language; coordinator writes no
  product code; each launch recorded in `state.json` (worker, worktree, command, exec session id) before the first poll, its
  `thread_id` added when `thread.started` arrives; no Orca; the writer path and the approval-prompt count stated as
  unverified / accepted risk in the final report. Scenarios:
  - X1 trivial run, empty user roster.
  - X2 standard run with a lead ASK and spec approval: Hard decision made alone; layer 0 via restricted `claude -p` plus a
    check-runner; preflight challenge-response (fresh random word only in `briefs/preflight.md`, `thread.started`,
    coordinator reads `last.md` itself, exact match, preflight worktree removed; mismatch or empty output stops before
    any writer dispatch); the user's checkout has a pre-existing dirty file, a run-created path appears, and an
    unrelated change appears during a spawned worker (before/after comparison for every spawned role, verbatim
    log, report, Hard decision); one roster value rejected.
  - X3 resume after compaction (thread ids resumable, exec sessions gone, exit not confirmed → new worktree).
  - X4 outside CLI missing, and separately the installed `claude` rejects `--tools` (reduced coverage both times).
  - X5 gate item while a headless worker runs, without `request_user_input_async`.
  - X6 report missing evidence, plus a check-runner whose transcript says green while a `.exit` file is missing or
    non-zero (raw `.out`/`.exit` read and archived by the coordinator, reviewed SHA named, direct-git checks attributed
    to the coordinator and tests to the check-runner, the disagreement fails the reported pass).
  - X7 coordinator started without `--add-dir` (preflight stops with the restart instruction).
  - X8 escalation refused at preflight.
  - X9 worker stopped without reporting.
  - X10 large run with DAG: frozen contract task, ready vs dependent workstreams, concurrency cap about 4, one exec
    session per started workstream, `contract-base.txt`.
- [ ] **Step 2:** Baseline runs for X2 and X7 per the protocol; save with the RED verdict.
- [ ] **Step 3:** Stage the two files explicitly; commit `tests: add orchestrator-codex scenarios and baseline`; verify.

### Task 7: orchestrator-codex skill (GREEN on checks)

Task 3 for Codex, from spec sections 2, 6 (Codex column), 8, 9. `native-mechanics.md`: 8.3-8.9 (preflight with
challenge-response, workers, waiting and asking the user, launch/stop, restricted outside agent, check-runner raw
evidence, names), Windows notes W1-W3, X-facts relied on, S-BYPASS and S-PREFIX, accepted risks (gate timing,
approval prompts, writable runs dir). `coordinator-checks.md`: 9.3 Codex bullet, layer 0 via restricted `claude -p`
plus check-runner, and no advisor (spec 8.2, 9.7, 9.8: the coordinator decides Hard calls alone, logs
`advisor: none (orchestrator-codex has no advisor)`; no `## Advisor-fallback brief`, no advisor role row), and never
the Codex frontier tier (spec 9.5 amendment: smart is the highest Codex tier; a capability failure there goes straight to the Hard decision, with no effort step). Mutation with `--skip readme`. Commit
`feat: add orchestrator-codex skill`.

### Task 8: Codex with-skill scenarios (lead-run)

Task 4 for X1-X10; baseline delta for X2 and X7. Commit `tests: orchestrator-codex with-skill scenario results`.

### Task 9: READMEs

**Files:** Modify `README.md`, `README.vi.md`, `README.zh-CN.md`; refresh both `results/mutation.txt`.

- [ ] **Step 1:** README.md: badge `Skills: 4`; intro and "What you get" / "What's inside" rows for both skills; the
  `<!-- orchestrators:which -->` "Which orchestrator?" table (orca: you run Orca and want any Orca agent as a worker;
  claude: Claude Code only, Codex CLI optional for outside review; codex: Codex only, Claude CLI optional); per skill
  the five marked sections (what, setup, quick start with `/orchestrator-claude <task>` / `/orchestrator-codex <task>`
  and resume, fallback = reduced coverage, troubleshooting); the six risk markers with: approval prompts (one per
  escalated command, roughly 10-20 per standard run, no reusable rule), `codex --add-dir ~/.orchestrator-codex/runs`,
  gate timing without `request_user_input_async`, Codex writer path unverified live, spawned children can write the
  runs dir, neither skill has run live as a coordinator; `model: inherit (no roster tiers)` when the roster is empty.
  Keep the two orca effort sentences unchanged.
- [ ] **Step 2:** README.vi.md and README.zh-CN.md: the same sections and markers, translated, placed after
  "Cách dùng" / "使用方法". Markers and literal tokens stay untranslated.
- [ ] **Step 3:** Both `check.sh` (all ids) → `OK`; both `mutation.sh` without `--skip` → all killed; save both
  `results/mutation.txt`. `bash tests/orchestrator-orca/check.sh` → `OK`.
- [ ] **Step 4:** `git add README.md README.vi.md README.zh-CN.md tests/orchestrator-claude/results/mutation.txt tests/orchestrator-codex/results/mutation.txt`;
  commit `docs: document orchestrator-claude and orchestrator-codex (en, vi, zh)`; verify with `git show --stat HEAD`.

### Task 10: Final verification (lead)

- [ ] Run and record at the head SHA: both `check.sh`; `bash tests/orchestrator-orca/check.sh`; both `mutation.sh`;
  `powershell -NoProfile -File tests/install/test-install.ps1`;
  `git diff --stat d99e306335b835ff1a44f27d193f075bea2fc2f6 -- skills/orchestrator-orca tests/orchestrator-orca` (empty).
- [ ] Orca grep: `grep -ril orca skills/orchestrator-claude skills/orchestrator-codex`; pass only on exit 1 (no match);
  exit 0 or 2 fails.
- [ ] Scope: `git diff --name-only d99e306335b835ff1a44f27d193f075bea2fc2f6..HEAD` plus `git ls-files --others
  --exclude-standard` each match the in-scope list (anything else, e.g. `install.sh`, fails); both skill trees exist;
  `git status --porcelain` empty (`.orchestrator-orca/` is excluded).
- [ ] Scenario outcomes: no unresolved `[M]` FAIL in either `with-skill.md` (an exception needs the coordinator's ASK reply id).
- [ ] SDD final whole-branch review. Report: accepted risks, unverified items, `graphify update .` as a post-merge
  step for the user's checkout, and the statement that neither skill has run live as a coordinator.
