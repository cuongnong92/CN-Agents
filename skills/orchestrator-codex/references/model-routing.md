# Model routing

Model and effort for every worker you start, from the roster, never from ids in this skill.

## Roster

User file: `~/.orchestrator-codex/roster.json`. It is read-only to the coordinator. Run copy: `<run dir>/roster.json`: the only roster this run writes, read first on resume.

```json
{"verified_at": "",
 "agents": {
   "<codex | claude>": {"efforts": ["medium", "high"],
     "tiers": {"frontier": "<value>", "smart": "<value>", "standard": "<value>", "cheap": "<value>"},
     "source": "user | <cache file path>",
     "rejected": {"<codex-exec | spawn | claude-p>": ["<value>"]}, "excluded": ["<value>"]}}}
```

Build it at step 1 (Start), before any worker starts:

1. Agents: `codex` (this session, `<codex> --version`) and `claude` (the outside agent, `claude --version`).
2. Copy the user file, if it exists, into the run copy. A missing or empty user file is not an error: the run copy starts empty.
3. Fill gaps in the run copy only; user entries win. `codex` with no user entry: tiers from `~/.codex/models_cache.json` (models with `visibility: "list"`, `slug` and `supported_reasoning_levels`; `efforts` is the levels every chosen model supports). Tiers by the cache's own descriptions, newest generation first: most capable is frontier, the everyday coding default is smart, efficient or balanced is standard, fast and affordable is cheap; tier words in names (pro, mini, nano) count. A tier no description fits stays empty. Never from memory. `claude` has no checkable cache: without user entries its tiers stay empty.
4. Codex frontier: Codex workers run on smart or below, never on the Codex frontier tier, whatever the roster holds. The run copy keeps that value under `excluded`; a value also listed under another tier stays excluded there. Log `codex frontier tier: not used (orchestrator-codex)` once per run.
5. Write the run copy and log a `Mechanical` entry `roster: <agent: tiers or agent default, ...>`. With no tiers at all, log `model: inherit (no roster tiers)` once per run (`claude -p` only).

Starting a worker: `codex exec` gets `-m <value>` and `-c model_reasoning_effort=<level>`; `spawn_agent` gets `model` and `reasoning_effort`; `claude -p` gets `--model <value>` and `--effort <level>`. Every Codex launch, resumes included, passes its tier's permitted (not `excluded`) id, else the nearest permitted tier's, never omitted; none: the role fails (Hard, decided alone; then the step 8 report). Only `claude -p` omits its model: a tier with no value runs on the agent default, logged as a `Taste` entry `model: agent default (<agent>, <role>)`.

Rejected value: when a launch fails for an unknown or refused model, record the value under `rejected` for that mechanism in the run copy, keep the user's entry, log it, and relaunch on the next permitted id (none: the stop above; `claude -p`: without `--model`).

## Tiers and roles

| Role | Agent | Tier | Effort |
|---|---|---|---|
| Lead, standard or large task | codex | smart | medium |
| Lead, small task | codex | standard | medium |
| Lead, trivial task | codex | cheap | high |
| Integrator | codex | smart | medium |
| Research specialist | codex (spawned) | standard | medium |
| Check-runner | codex | standard | medium |
| Same-vendor fallback reviewer or lens | codex | smart (above the lead's when it has one) | medium |
| Plan challenge (at the plan ask, spec and plan together) | claude | frontier | medium |
| Cross-model reviewer, every wave | claude | smart | high |
| Security lens | claude | smart | high |
| Other risk lenses (data-migration, API contract) | claude | smart | medium |

A missing tier takes the nearest higher one the agent has, else the nearest lower one; log the substitution.

## Effort

Only `medium` and `high`; never `low` or any level above `high` (`xhigh`, `max`, `ultra`).

- Codex workers: `medium`; Codex cheap tier: `high`. No other Codex effort level exists, in any role or wave.
- Outside agent (`claude -p`): frontier tier always `medium`, never raised; else per the role table; rejected `high` falls back to `medium`, `medium` to its default.

Every Codex launch and resume resolves its tier first, then passes its effective tier's level (preflight, check-runners and `exec resume` included). A rejected or unlisted Codex level: `medium` falls back to the agent default (flag omitted); a cheap `high` is a routing failure: a different permitted tier at `medium`, else Hard, decided alone. Log it in the run copy.

## Vendor choice

- Every headless and spawned worker: Codex, this session's agent.
- Outside agent: `claude`, the vendor the lead is not. The cross-model reviewer, the risk lenses and the plan challenger all run on it as restricted `claude -p` (`## Outside agent` in `references/native-mechanics.md`), their checks in a check-runner. No other agent or model counts as cross-model review.
- Outside agent missing (`claude --version` fails), refused (`UNAVAILABLE`, not authenticated), failing after one same-tier restart, or its read-only restriction rejected or broken: never ask the user to install or sign in to it, never run it unrestricted. A fresh same-vendor reviewer (headless `codex exec` in a detached review worktree, above the lead's tier when the roster has one, never the Codex frontier) runs that layer (0, 3 or 4), logged and reported as `reduced coverage: same-vendor review (<reason>)`, never a cross-model pass.

## Escalation

When a worker fails with what looks like a capability gap, retry once, one tier up. One tier up means the next tier's value in the run copy, never on the Codex frontier tier: cheap or standard Codex workers may go up to smart. A capability failure on a smart Codex worker, or a failed tier-up, goes straight to your Hard decision, made alone; if that decision does not settle it, set the workstream `failed` in `state.json`, log it, and list it in the final report as blocked, with its branch and last commit; never as done.

Environment or tooling failures (worktree lost, tool error, refused approval) get no tier-up: fix the cause, or restart the work once on the same tier. If the restart also fails, set the workstream `failed` (a review: `unavailable`, then the same-vendor fallback above) and report it blocked, as above.

A lost worker whose exit is confirmed is resumed in place first; a new worktree only when that resume is impossible. Lost: no ASK or DONE. Resume: a reply (`references/native-mechanics.md`) with the re-entry line, the Restart facts below and "uncommitted changes are your own unreviewed draft", then `## Launch check` (`references/coordinator-checks.md`). Impossible: thread not resumable, or worktree missing.

Restart, for a lost or stalled worker: write `{{run_dir}}/briefs/<name>-restart.md`, a `Restart:` block naming the previous branch, its last commit (full SHA), what is settled, what remains, and "start from that commit; do not redo settled work", from the run-dir copies, never from memory.

Retry only after a confirmed exit (`references/run-records.md`).

Every retry (tier-up, stall or restart) is a new worktree and a new `codex exec`, never a resume of the old one: `git worktree add -b <run>-<workstream>-retry<n> <wt> <last commit SHA>`, that SHA as `{{base_ref}}`, launched per `## Workers` (`references/native-mechanics.md`). Its brief: the original plus the Restart block or failure summary, as a new file.

## SDD inside a lead

SDD's own model rules govern a lead's subagents; this file governs only the workers you start.
