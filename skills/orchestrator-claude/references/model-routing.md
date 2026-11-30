# Model routing

Model and effort for every worker you start, from the roster, never from ids in this skill.

## Roster

User file: `~/.orchestrator-claude/roster.json`. It is read-only to the coordinator. Run copy: `<run dir>/roster.json`, the only roster this run writes.

```json
{"verified_at": "",
 "agents": {
   "<claude | codex>": {"efforts": ["medium", "high"],
     "tiers": {"frontier": "<value>", "smart": "<value>", "standard": "<value>", "cheap": "<value>"},
     "source": "user | <cache file path>",
     "rejected": {"<agent | bash-codex>": ["<value>"]}, "excluded": ["<value>"]}}}
```

Build it at step 1 (Start), before any worker starts:

1. Agents: `claude` (this session, `claude --version`) and `codex` (the outside agent, `codex --version`).
2. Copy the user file, if it exists, into the run copy. A missing or empty user file is not an error: the run copy starts empty.
3. Fill gaps in the run copy only; user entries win. `codex` with no user entry: tiers from `~/.codex/models_cache.json` (models with `visibility: "list"`, `slug` and `supported_reasoning_levels`; `efforts` is the levels every chosen model supports). Tiers by the cache's own descriptions, newest generation first: most capable is frontier, the everyday coding default is smart, efficient or balanced is standard, fast and affordable is cheap; tier words in names (pro, mini, nano) count. A tier no description fits stays empty. Never from memory. `claude` has no checkable cache: without user entries its tiers stay empty.
4. Agent path: a `claude` tier value goes to the `Agent` `model` parameter only when the session's `Agent` schema lists it; any other value counts as rejected for the `agent` path (below).
5. Codex frontier: the outside agent runs on smart or below, never on the Codex frontier tier, whatever the roster holds. The run copy keeps that value under `excluded`; a value also listed under another tier stays excluded there. Log `codex frontier tier: not used` once per run.
6. Write the run copy and log a `Mechanical` entry `roster: <agent: tiers or agent default, ...>`. With no tiers at all, log `model: inherit (no roster tiers)` once per run.

Starting a worker: `Agent` gets `model` (the tier's value) and `effort`; `codex exec` gets `-m <value>` and `-c model_reasoning_effort=<level>`. A tier with no value: omit `model`; the worker runs on the agent default, logged as a `Taste` entry `model: agent default (<agent>, <role>)`. Omit `-m` only when the effective Codex default (`model` in `~/.codex/config.toml`) is known and not `excluded`; otherwise use the nearest permitted tier's value, and with none that layer is `reduced coverage: same-vendor review (codex default not established)`.

Rejected value: when the `Agent` tool rejects a `model` value, or a worker fails at launch for an unknown model, record the value under `rejected` for that mechanism in the run copy, keep the user's entry, log it, and restart the worker with `model` omitted (the agent default; `inherit` only if the live schema lists it). Same for a `codex exec -m` value: record it under `bash-codex`; relaunch per the `-m` rule above.

## Tiers and roles

| Role | Tier | Effort |
|---|---|---|
| Lead, standard or large task | smart | medium |
| Lead, small task | standard | medium |
| Lead, trivial task | cheap | high |
| Plan challenge (at the plan ask, spec and plan together) | Codex smart | high |
| Advisor fallback (no native advisor available) | frontier | medium |
| Cross-model reviewer, every wave | smart | high |
| Same-vendor fallback reviewer | above the lead's, if any | high (frontier: medium) |
| Security lens | smart | high |
| Other risk lenses (data-migration, API contract) | smart | medium |
| Research specialist | standard | medium |
| Integrator | smart | medium |

A missing tier takes the nearest higher one the agent has (for `codex`: smart at most), else the nearest lower one; log the substitution.

## Effort

Only `medium` and `high`; never `low` or any level above `high` (`xhigh`, `max`, `ultra`).

- Frontier tier: always `medium`, never raised.
- Cheap tier: `high` by default.
- Smart and standard tiers: `high` for reviews (cross-model, security lens, every re-review), `medium` for the rest, per the role table.

If the agent rejects a level or `efforts` lacks it: `high` falls back to `medium`; `medium` falls back to no effort (the agent's default). Record it in the run copy and log it.

## Vendor choice

- Every `Agent` worker (leads included): Claude, this session's agent.
- Outside agent: `codex`, the vendor the lead is not. The cross-model reviewer, the risk lenses and the plan challenger all run on it (`## Outside agent` in `references/native-mechanics.md`). No other agent or model counts as cross-model review.
- Outside agent missing (`codex --version` fails), refused (`UNAVAILABLE`, not authenticated) or failing after one same-tier restart: never ask the user to install or sign in to it. A fresh same-vendor reviewer (an `Agent` with `isolation: "worktree"` and the Reviewer Start, `references/native-mechanics.md`) runs that layer (0, 3 or 4), on a higher tier than the lead's when the roster has one, logged and reported as `reduced coverage: same-vendor review (<reason>)`, never a cross-model pass.

## Escalation

When a worker fails in a way that looks like a capability gap (wrong approach repeated, shallow analysis, cannot hold the context), retry once, one tier up. One tier up means the next tier's value in the run copy (for `codex`, never its frontier tier); if there is none (agent default), raise effort from `medium` to `high` if the tier allows it (not frontier), else treat it as the next step. If the retry also fails, treat it as a Hard decision: raise effort from `medium` to `high` once, on a non-frontier tier. If that fails too, set the workstream `failed` in `state.json`, log it, and list it in the final report as blocked, with its branch and last commit; never as done.

Environment or tooling failures (worktree lost, tool error) get no tier-up: fix the cause, or restart the work once on the same tier. If the restart also fails, set the workstream `failed` (a review: `unavailable`, then the same-vendor fallback above) and report it blocked, as above; no effort raise.

A lost worker whose exit is confirmed is resumed in place first; a new worktree only when that resume is impossible. Lost: no ASK or DONE. Resume: `SendMessage` (`references/native-mechanics.md`) with the re-entry line, the Restart facts below and "uncommitted changes are your own unreviewed draft". Impossible: agent id from an earlier coordinator session, or worktree missing.

Restart, for a lost or stalled worker: write `{{run_dir}}/briefs/<name>-restart.md`, a `Restart:` block naming the previous branch, its last commit (full SHA), what is settled, what remains, and "start from that commit; do not redo settled work", built from the run-dir copies, never from memory.

Retry only after a confirmed exit (`references/run-records.md`).

Every retry (tier-up, stall or restart) is a new `Agent` with `isolation: "worktree"`, never a resume of the old one: its Start block uses branch `<run>-<workstream>-retry<n>` and the last commit SHA as `{{base_ref}}`, plus `model`/`effort` per `## Roster`. Its brief: the original plus the Restart block or failure summary, as a new file.

## SDD inside a lead

SDD's own model rules govern a lead's subagents; this file governs only the workers you start.
