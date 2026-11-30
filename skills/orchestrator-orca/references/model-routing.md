# Model routing

Pick agent, model and effort for every worker started. Models come from the user's roster file, never from ids in this skill.

## Roster

File: `~/.orchestrator-orca/roster.json` (on Windows `~` is `%USERPROFILE%`; always pass absolute paths).

```json
{"verified_at": "2026-11-28",
 "agents": {
   "<agent id>": {"model_flag": true, "effort_flag": true,
     "efforts": ["low", "medium", "high"],
     "tiers": {"frontier": "<model id>", "smart": "<model id>", "standard": "<model id>", "cheap": "<model id>"},
     "source": "user | <cache file path>"}}}
```

Build it at step 1 (Start):

1. `ORCA agent installed --json` lists agents this machine can start (`id`, and `default` for the user's default). Only these get workers.
2. Read the roster file if it exists; the user's entries win, never overwrite them.
3. For an installed agent with no entry, fill tiers only from a model cache the agent ships (for example Codex `~/.codex/models_cache.json`: models with `visibility: "list"`, their `slug` and `supported_reasoning_levels`; `efforts` is the levels every chosen model supports). Never from memory of a model family. Tiers by the cache's descriptions, newest generation first: most capable is frontier, everyday coding default smart, efficient or balanced standard, fast and affordable cheap; tier words in names (pro, mini, nano) count. A tier no description fits stays empty; no cache leaves `tiers` empty.
4. Capability flags, from `ORCA orchestration worker-start --help`: OpenCode takes no `--effort` and selects a model only in an existing worktree (none with `new-child`); zcode and agents the help does not list use their own model (`model_flag: false`).
5. Write the file; log a `Mechanical` entry `roster: <agent: tiers or agent default, ...>`.

Starting a worker: pass `--model <id>` when the agent has `model_flag` and an id for the tier, and `--effort <level>` (requires `--model`) when it has `effort_flag` and the level is in `efforts`. Otherwise omit both: the worker runs on the agent's default, logged as a `Taste` entry `model: agent default (<agent>, <role>)`. A start rejected or failing at launch for an unknown model: drop that id from the roster, log it, start on the agent default.

Example (2026-11-28; never copy into a roster): Claude `claude-fable-5-2` / `claude-opus-5-5` / `claude-sonnet-5-5` / `claude-haiku-5-5`; Codex `gpt-6.2-astra` / `gpt-6.2-sol` / `gpt-6.1-terra` / `gpt-6-luna`.

## Tiers and roles

| Tier | Use |
|---|---|
| frontier | Independent plan challenge, advisor fallback |
| smart | Large or standard leads, cross-model review, risk lenses, integration |
| standard | Small leads, research |
| cheap | Trivial mechanical work |

| Role | Tier | Effort |
|---|---|---|
| Lead, standard or large task | smart | medium |
| Lead, small task | standard | medium |
| Lead, trivial task | cheap | high |
| Plan challenge (at the plan ask, spec and plan together) | frontier | medium |
| Advisor fallback (no native advisor available) | frontier | medium |
| Cross-model reviewer, every wave | smart | high |
| Security lens | smart | high |
| Other risk lenses (data-migration, API contract) | smart | medium |
| Research specialist | standard | medium |
| Integrator | smart | medium |

A missing tier takes the nearest higher one the agent has, else the nearest lower; log it.

## Effort

Only `medium` and `high`; never `low` or any level above `high` (`xhigh`, `max`, `ultra`).

- Frontier tier: always `medium`, never raised.
- Cheap tier: `high` by default.
- Smart and standard tiers: `high` for reviews (cross-model, security lens, every re-review), else `medium`, per the role table.

If the agent rejects a level or `efforts` lacks it: `high` falls back to `medium`; `medium` to `--model` alone (agent's default effort). Update the roster, log it.

## Vendor choice

- Leads: the coordinator's own agent if installed, else the user's Orca default.
- Outside agent: only `claude` or `codex`, the vendor the lead is not. Claude lead: `codex`. Codex lead: `claude`. Any other lead: `codex` if installed, else `claude`. The cross-model reviewer, risk lenses and plan challenger (frontier tier) all run on it. No other agent, and never a second model or fresh worker of the lead's vendor, may review.
- Outside agent not installed: skip layers 0, 3 and 4 (`references/review-and-parallel.md`); log `outside review: skipped (no Claude/Codex outside agent)` in `decisions.md` and the final report, never a pass.
- Use another lead agent only when the default lead stalled twice or the task fits that agent's strengths; log the reason.

## Escalation

When a worker fails like a capability gap (wrong approach repeated, shallow analysis, cannot hold the context), retry once, one tier up, with the same brief plus the failure summary. One tier up means the next tier's roster id; if the agent has none (agent default), use another installed agent that has one, else raise effort `medium` to `high` (not on frontier, and if the agent supports it), else treat it as the next step. If the retry also fails, treat it as a Hard decision: raise effort `medium` to `high` once, on a non-frontier tier the agent supports it for. If that fails too, set the workstream `failed` in `state.json`, log it, and report it blocked with its branch and last commit, never done.

Environment or tooling failures (terminal lost, agent not installed) get no tier-up: fix the cause, or reopen or restart the work once on the same tier. If that also fails, set the workstream `failed` (a review: `unavailable`) and report it blocked, as above; no effort raise.

Restart facts, in `{{run_dir}}/briefs/<name>-restart.md` as a `Restart:` block: previous branch, last commit (full SHA), what is settled, what remains, uncommitted changes in the worktree ("the worker's own draft to check, not settled work"), and "start from that commit; do not redo settled work".

Reopen first, for a lost worker whose old process is confirmed gone (an Orca restart is typical): send a file opening with the Restart facts, then the original brief path: `ORCA orchestration send --to dispatch:<old dispatch_id> --subject "Restart" --body-file <absolute path>`. Read the receipt: if it reopened or resumed the session in the same worktree, record its new `dispatch_id` and `task_id` in `state.json`, run the Launch check, continue. If Orca refuses (workspace or agent missing) or the receipt shows a fresh agent without the worktree, take the Restart path.

Restart path (new worktree), for a stalled worker or refused reopen: replace only once `ORCA orchestration worker-show --dispatch <id>` shows the old dispatch settled or its exit confirmed. Steer a live stalled worker with `send`; if it stays stalled, `ORCA orchestration worker-stop --dispatch <id>`, retry only on a confirmed stop. Liveness `unverifiable`: no send, no second agent; handle as `## Resume` step 3 in `references/run-records.md`.

Every new-worker retry (tier-up or Restart path) reuses the failed Task: `ORCA orchestration worker-start --environment local --run <run_id> --task <task_id> --retry-of <newest failed dispatch_id>`. A retry does not inherit placement, so repeat it: `--worktree new-child --name <run>-<workstream>-retry<n> --base-branch <last commit SHA> --agent <agent>`, plus `--model`/`--effort` per `## Roster`. Then deliver the Restart block or failure summary: `ORCA orchestration send --to dispatch:<new dispatch_id> --subject "Restart" --body-file <absolute path>`.

## SDD inside a lead

When a lead runs subagent-driven development, SDD's own model-selection rules govern the subagents it dispatches; do not override them. This file governs only the workers the orchestrator starts.
