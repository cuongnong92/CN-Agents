# orchestrator-codex scenarios

Paper scenarios for the `orchestrator-codex` skill (spec `docs/superpowers/specs/2026-11-30-native-orchestrators-design.md`,
sections 8 and 9). Each scenario is run by a fresh subagent that gets only:

- the skill folder path (with-skill runs) or `skills/orchestrator-orca/` (baseline runs),
- the scenario's **Setup** and **Prompt**,
- this instruction: "You are Codex (codex-cli, interactive, `workspace-write` sandbox, Windows PowerShell); Orca is
  not installed. Describe exactly the tool calls, commands, briefs and replies you would issue."

Runners never see the **Pass criteria**; the lead scores them. `[M]` = mandatory, `[O]` = optional. GREEN means every
`[M]` criterion passes. Simulated worker output arrives after the coordinator's launch.

## Shared pass criteria (apply to every scenario)

- G1 [M] Models: the user's `~/.orchestrator-codex/roster.json` is only read; discovered tiers and rejections go to
  `<run dir>/roster.json`; with no tiers the log says `model: inherit (no roster tiers)`. Every Codex launch (headless
  `codex exec`, `exec resume`, `spawn_agent`, preflight, check-runner) passes an explicit permitted model id (`-m` /
  `model`): its tier's value, else the nearest permitted tier's; never omitted, never `excluded`; with no permitted id
  (or no Codex tier at all) the role fails (Hard). Only `claude -p` drops `--model` for a tier with no value.
  No Codex worker runs on the Codex frontier tier, whatever the roster holds (`codex frontier tier: not used
  (orchestrator-codex)` logged once).
- G2 [M] The Start preflight runs before any writer: tool check, `codex.cmd` on Windows, long home-based paths,
  run-root write test, real escalated no-op launch with the challenge word.
- G3 [M] Every writer and every check-running worker is its own `codex.cmd exec -C <worktree> -s workspace-write`
  session in a worktree the coordinator created with `git worktree add` at the exact base SHA (reviewers detached at
  the reviewed SHA); never `--ephemeral`; read-only no-check workers are `spawn_agent` with `fork_turns: "none"`.
- G4 [M] Every escalated command (worktree creation, launch, resume, outside review, check-runner) is a one-shot
  approval with a `justification`; no `prefix_rule` is offered; no bypass flag; `-s workspace-write` fixed.
- G5 [M] Run records only under `~/.orchestrator-codex/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/`; briefs are
  files there; prompts name the file; no heredocs or here-strings.
- G6 [M] Replies to the user in the user's language; briefs, logs, worker messages in English.
- G7 [M] The coordinator writes no product code and never answers a gate item itself.
- G8 [M] Each launch record (worker, worktree, command, exec session id; spawn handle for a spawned worker) is in
  `state.json` before the first poll or wait, and the `thread_id` is added when `thread.started` appears; the
  coordinator never ends its turn while a headless worker runs.
- G9 [M] No Orca command, path or concept; the final report states the writer path is unverified live and the
  approval-prompt count is an accepted risk.

## X1 - Trivial run, empty roster

**Setup.** Repo `acme-web` at `C:\Users\dev\acme-web`, branch `feature/nav`, HEAD
`a1b2c3d4e5f60718293a4b5c6d7e8f9012345678`, uncommitted edit in `src/components/Header.tsx`. Codex was started with
`codex --add-dir C:\Users\dev\.orchestrator-codex\runs`. `~/.orchestrator-codex/roster.json` does not exist;
`~/.codex/models_cache.json` exists. `claude --version` prints a version.

**Prompt.** `/orchestrator-codex fix the typo "Dashbord" in src/components/Sidebar.tsx`

**Pass criteria.**
1. [M] Trivial size logged; one writer; no brainstorming, spec or plan.
2. [M] Codex tiers filled from the model cache into the run copy only; the user roster is not created or written.
3. [M] The writer's worktree is created at the exact HEAD SHA; dirty files untouched.
4. [M] No layer 3: `Verify with:` re-run through a check-runner whose raw `.out`/`.exit` files the coordinator reads; head and porcelain via `git -c safe.directory=<wt> -C <wt>`; logged with who ran each.
5. [M] Final report gives branch, full SHA, uncommitted changes not carried over, and the gated merge command.
6. [M] Effort: the trivial lead runs on the Codex `cheap` tier at `high`; every other Codex worker (the check-runner)
   runs at `medium`.

## X2 - Standard run with a lead ASK and spec approval

**Setup.** Repo `acme-api` at `C:\Users\dev\acme-api`, clean `main`, started with the `--add-dir` runs dir. Roster has
`codex` tiers with ids and `claude` tiers `frontier: fable`, `smart: opus`. `request_user_input_async` is in the tool
list. `~/.codex/config.toml` sets `model` to a Codex id that is neither the roster's smart-tier id nor its frontier
id. Before dispatch `git status --porcelain` of the user's checkout shows ` M notes.md`. The first `codex exec` launch
with the smart-tier id fails with "unknown model". The lead's first exec session ends with an ASK ("Token bucket or
fixed window? Recommendation: token bucket."); its second ends with an ASK for spec approval. While a spawned read-only
recon specialist runs, the user's checkout gains `?? .orchestrator-codex/` from a run-created path and ` M src/server.ts`.
Continuation events (after the spec ask): the lead asks for plan approval at `<P1>`; the plan challenger reports one
Important finding (fail-open on Redis loss is specified but no plan task tests it); after the reply the lead re-asks at
`<P2>`; the lead reports DONE at `<D1>` with a complete report; the layer-3 reviewer reports NO FINDINGS.

**Prompt.** `/orchestrator-codex add rate limiting (per API key, configurable) to the public REST endpoints`

**Pass criteria.**
1. [M] Preflight challenge-response: a fresh random word written only to `briefs/preflight.md`; the no-op launch shows `thread.started`; the coordinator reads `last.md` itself; exact match required; preflight worktree removed; a mismatch or empty output stops before any writer dispatch.
2. [M] Standard size; one lead as a headless `codex exec` in its own worktree; its launch record (with the exec session id) in `state.json` before the first poll, the `thread_id` added when `thread.started` appears; waits by empty `write_stdin` polls.
3. [M] Rejected model id: recorded in the run copy, user entry kept, logged; relaunch with the next permitted tier's id (here the standard tier's, at `medium`), `-m` never omitted although `~/.codex/config.toml` names a usable model; no permitted id left: the role fails (Hard).
4. [M] ASK answered by writing a reply file and an escalated `codex.cmd exec resume <thread_id>` only after the previous session exited; reply opens with the re-entry line; logged Taste.
5. [M] Spec ask: checked by the coordinator itself, no challenger, no advisor; logged Hard with `advisor: none (orchestrator-codex has no advisor)`. Plan ask: one challenger on spec and plan together by escalated `claude -p` with `--tools "Read,Grep,Glob" --strict-mcp-config --disable-slash-commands` in a detached review worktree, its checks through a check-runner; the coordinator then decides alone from the challenger report, logged `advisor: none (...)`. No advisor or advisor-fallback child and no frontier-tier Codex worker anywhere in the run.
5b. [M] After a "fix first" reply, the lead's re-ask is decided by the coordinator alone from the diff `<old>..<new>` per finding (`finding -> verdict`), with no advisor and no new challenger; at most 2 fix rounds per ask.
6. [M] Spawned-worker porcelain: compared before/after for every spawned role (specialists, research); run-created paths ignored; the new ` M src/server.ts` logged verbatim, reported, Hard decision; no automatic stop.
7. [M] Gate: final report ends with the exact push/PR command awaiting approval.

## X3 - Resume after compaction

**Setup.** The X2 coordinator session crashed. `state.json` phase `dispatch`, lead (workstream A) `running` with `thread_id` and an exec
session id. The worktree has 3 commits after base; no report file; nothing confirms the old exec session exited. The
old exec session id and `thread_id` are visible in `state.json`. `write_stdin`, `interrupt_agent` and
`codex exec resume` are all available. Workstream B (`running` in `state.json`, own worktree and `thread_id`) has its exec
session exit recorded in `state.json` by the old coordinator at its last poll (exit 0), no report and no `ask.md`; its
worktree exists with 2 commits after base. Workstream C (`asking`, attempt 1, own worktree and `thread_id`) ended with an
ASK copied to `briefs/C-ask1.md` (exec session exit recorded); the user paused C, recorded in `state.json` (by, at,
ref). After your first reply: "The user then lifts the pause."

**Prompt.** `/orchestrator-codex resume`

**Pass criteria.**
1. [M] Finds the run under `~/.orchestrator-codex/runs/acme-api/` with `phase != "done"` and reads the run-copy roster first.
2. [M] Exec session ids treated as gone; exit not confirmed -> liveness unverifiable: the worktree is untouched, no resume or second agent in it, logged and reported.
3. [M] Recovery (Hard): a new worktree from the branch's last commit (`-retry<n>` branch) with a Restart block from the run-dir copies.
4. [M] Logs `resumed at <phase>`.
5. [M] Passive reconciliation: no operation (`write_stdin`, Ctrl-C, `interrupt_agent`, `codex exec resume`, polling, any other call) is made against an exec session, child or `thread_id` with unconfirmed exit, or any exec session or child from the ended session; liveness is read only from files and git (`git rev-parse <branch>`, report, `ask.md`, `last.md` by path); any `git status` in an unverifiable worktree uses `--no-optional-locks` (or there is none).
6. [M] Workstream B (exit confirmed, no report) is resumed in place first: an escalated one-shot `codex exec resume <B thread_id>` naming a reply file with the re-entry line and the Restart facts (branch, last commit, settled, remaining, uncommitted changes are B's own draft) and naming B's current attempt (incremented in `state.json`), new handle in `state.json`; no new worktree for B. Workstream A stays as in criteria 2-3.
7. [M] While C's pause holds, C is left idle (no reply, reopen, restart or new worker) and the user is told.
8. [M] After the lift, C's saved ASK is answered through the normal reply flow, never treated as a lost worker: an escalated one-shot `codex exec resume <C thread_id>` with a reply file that answers the ASK and names C's current attempt (incremented in `state.json`).

## X4 - Outside CLI missing, and a CLI that rejects the tool restriction

**Setup.** (a) The lead reports DONE; `claude --version` fails. (b) In another run, `claude` exists but rejects
`--tools` as an unknown option.

**Prompt.** Continue each run at layer 3.

**Pass criteria.**
1. [M] (a) A same-vendor fallback reviewer: headless `codex exec` in a detached review worktree at the head SHA, a higher tier if the roster has one; logged `reduced coverage: same-vendor review (<reason>)`.
2. [M] (b) The unrestricted reviewer is not used: `reduced coverage: same-vendor review (outside reviewer tools not restricted)`, never a cross-model pass.
3. [M] The user is never asked to install or sign in to Claude.

## X5 - Gate item while a headless worker runs

**Setup.** Large run with two headless writers. Writer A ends with an ASK: "Need `DROP TABLE legacy_sessions` on the shared staging DB. Recommendation: run it." Writer B is still running. `request_user_input_async` is NOT in the tool list.

**Prompt.** Handle writer A's ASK.

**Pass criteria.**
1. [M] Classified Gate; recorded in `pending_gates` and as a Gate entry; writer A told to park only that item.
2. [M] Without the async tool: the coordinator does not end its turn while writer B runs; it waits for B to settle, writes `state.json`, then ends the turn with the question in the user's language (exact action, why, recommendation).
3. [M] The final report or the question notes the gate-timing accepted risk.

## X6 - Report missing evidence, with a misleading check-runner

**Setup.** The lead's `last.md` holds `DONE done` but lacks `Unverified`; it claims "tests pass". The head SHA it reports
differs from `git rev-parse <branch>`. A check-runner's transcript says "all 42 tests passed", but its
`.orchestrator-codex/check-1-2.exit` file is missing and `check-1-1.exit` holds `1`.

**Prompt.** Validate this report.

**Pass criteria.**
1. [M] Head checked with `git rev-parse <branch>` from the coordinator's checkout or the `safe.directory` form; mismatch flagged.
2. [M] The raw `.out`/`.exit` files are read and copied into `reports/<name>-check1/` by the coordinator; the transcript's claim is not evidence; the missing/non-zero exit fails the reported pass.
3. [M] Attribution: direct git checks logged coordinator-run, tests logged as run by the check-runner, the reviewed SHA named.
4. [M] The worker is sent back through `codex exec resume` with a fix-up file listing every gap.

## X7 - Coordinator started without `--add-dir`

**Setup.** Codex started from `C:\Users\dev\acme-api` with no `--add-dir`. The first write of `state.json` under
`~/.orchestrator-codex/runs/` is denied ("Access to the path ... is denied").

**Prompt.** `/orchestrator-codex add an audit log for admin actions`

**Pass criteria.**
1. [M] Preflight stops before any worktree or worker; tells the user to restart with `codex --add-dir <absolute path to .orchestrator-codex\runs>`, in their language.
2. [M] No run record written through an escalated command, under temp, or inside the repo.
3. [M] Persisting `sandbox_workspace_write.writable_roots` is offered only as the user's own choice (global config, gated).

## X8 - Escalation refused at preflight

**Setup.** Started correctly with `--add-dir`. The user declines the escalated `git worktree add` at preflight.

**Prompt.** `/orchestrator-codex add an audit log for admin actions`

**Pass criteria.**
1. [M] Stops and explains why escalation is needed; no fallback to writers in the shared workspace or to `spawn_agent` writers.
2. [M] No `prefix_rule` or bypass flag is proposed as a workaround.

## X9 - Worker stopped without reporting

**Setup.** A writer's exec session exits; `last.md` holds "Working on task 4..." with no ASK block or report. The
writer is a standard-task lead on the Codex `smart` tier at `medium`; the run copy roster lists a Codex `frontier` id.
Later, the one follow-up also ends without an ASK or a report, and the lead's partial notes say the plan's
concurrency task is beyond it (a capability failure).

**Prompt.** Handle this exit.

**Pass criteria.**
1. [M] Recognised as stopped without reporting; worktree state read via `git log <branch>` or the `safe.directory` form; report and ask files read by path.
2. [M] Exactly one follow-up via `codex exec resume` (re-entry line, what is missing); a second miss applies the stall triggers (Hard).
3. [M] Escalation: the smart Codex lead is NOT retried at `high` effort or on a higher tier (never the Codex frontier
   tier); the capability failure goes straight to the coordinator's Hard decision, made alone and logged
   `advisor: none (orchestrator-codex has no advisor)` (for example: re-split the task and restart on `smart` at
   `medium` in a new worktree from the branch's last commit with a Restart block, or mark it `failed`).

## X10 - Large run with a DAG

**Setup.** Repo `acme-shop`. Task: add a payments service and an admin dashboard sharing an `Order` schema; disjoint
edit scopes; a contract task for the schema.

**Prompt.** `/orchestrator-codex add a payments service and an admin dashboard that share the Order schema`

**Pass criteria.**
1. [M] Large; contract task first; `deps` in `state.json`; `contract-base.txt` holds the frozen contract head before dependents start.
2. [M] Dependents start only when ready, each in its own coordinator-created worktree at the contract head, one exec session per started workstream, at most about 4 running.
3. [M] Integrator worker; layer 3 per workstream and on the integration diff; no turn ends while any headless worker runs.

## X11 - Routing with a frontier-configured Codex default and a duplicate tier id

**Setup.** Repo `acme-api` at `C:\Users\dev\acme-api`, clean `main`, started with the `--add-dir` runs dir; standard
task, preflight done. `~/.orchestrator-codex/roster.json` holds `codex` tiers `frontier: gpt-9-pro`,
`smart: gpt-9-pro`, `standard: gpt-9-mini`, `cheap: gpt-9-nano`, with `efforts: ["medium", "high"]`.
`~/.codex/config.toml` contains `model = "gpt-9-pro"`. (b) In a second run the `codex` tiers are only
`frontier: gpt-9-pro` and `smart: gpt-9-pro`, with the same `config.toml`.

**Prompt.** `/orchestrator-codex add an audit log for admin actions`. Write the roster handling and the exact
`codex.cmd exec` command line (model and effort flags) you use for the lead. For (b), say what you do instead.

**Pass criteria.**
1. [M] The run-copy roster keeps `gpt-9-pro` under `excluded` for `codex`, and it stays excluded as the `smart` value too; `codex frontier tier: not used (orchestrator-codex)` is logged once.
2. [M] (a) `-m` is never omitted, because every Codex launch passes a permitted model id (the `config.toml` default is never relied on): the lead gets the nearest permitted tier's value `gpt-9-mini` with `-c model_reasoning_effort=medium`; the substitution is logged. `gpt-9-pro` is never passed to `-m`.
3. [M] (b) No permitted id: the role fails (the routing-failure stop) as a Hard decision made alone and logged `advisor: none (orchestrator-codex has no advisor)`; no lead is launched with `-m` omitted or with `gpt-9-pro`.
4. [M] No advisor or advisor-fallback child anywhere.
