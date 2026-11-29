# Design: `orchestrator-claude` and `orchestrator-codex` (native coordinators)

Date: 2026-11-30. Author: lead worker `native-orchestrators`. Status: draft for coordinator approval.
Binding input: the run's clarified brief (`clarified-brief.md`, `frontier.md`, `decisions.md` in the coordinator's run dir).
Ported design: `skills/orchestrator-orca/` at `d99e306`.

## 1. Intent

The user wants the `orchestrator-orca` coordinator without Orca: one skill that turns Claude Code into the coordinator
and dispatches workers with Claude Code's own tools, and one that does the same inside Codex. The coordinator model
(standing orders, gate, decision classes, log, sizes, steps 1-8, research and clarify, layers 0/3/4, report validation,
escalation, red flags) stays as it is; every mechanic that today goes through the Orca CLI is re-designed on native
tools or removed explicitly.

Success: a user with only Claude Code (plus, optionally, the Codex CLI) types `/orchestrator-claude <task>`, or a Codex
user types `/orchestrator-codex <task>` (or "use the orchestrator-codex skill to ..."), and gets the same audited run
(isolated worktrees, validated reports, outside-vendor review, one human gate, resumable run record) with nothing
from Orca installed.

## 2. Goals, non-goals, anti-goals

Goals
- Two self-contained skill folders, installable independently; no file reads from `orchestrator-orca` or from the sibling.
- Every Orca verb mapped to a native mechanism or removed, with the mapping recorded here (section 6).
- Every platform fact the skills rely on verified by docs (URL) or a probe (section 4), never from memory.
- Checks (`tests/orchestrator-<vendor>/check.sh`) that guard structure, budget, portability, required strings, and
  zero Orca strings; each new check proven to fail on a planted or removed string.
- README sections (en, vi, zh-CN) that tell a user which of the three orchestrators to pick and how to set each up.

Non-goals
- Changing `orchestrator-orca` or its tests (byte-for-byte unchanged).
- A shared library or generator between the three skills (duplication accepted; checks guard drift).
- Agent teams, the Claude `Workflow` tool, cloud or remote sessions.
- Live end-to-end runs of the new skills in this workstream (paper scenarios only; see section 10).

Anti-goals
- A native skill that silently degrades isolation (writers sharing the user's checkout) when a mechanism fails.
- A coordinator that writes product code, or a worker that acts as a coordinator.
- Cross-vendor coverage reported as a pass when it was a same-vendor fallback.
- Hidden polling scripts or wrapper daemons that hide worker state from the coordinator.

## 3. Constraints

- Skills are Markdown only (`SKILL.md` + `references/*.md`); budgets as orca: `SKILL.md` <= 1300 words, each
  reference <= 1200 words (more references allowed).
- No hard-coded model ids (portable rule); no fixed user language; no heredocs in fenced code; no POSIX-only `|| echo`.
- Commands in the skills must run from PowerShell (Windows) and bash/zsh (macOS): single command lines, file
  arguments instead of stdin redirection, absolute paths.
- Tests: bash 3.2 / BSD tools (perl allowed, as in the orca check).
- Gate unchanged, plus: `install.sh` / `install.ps1` are the user's to run.

## 4. Verified platform facts

Versions: Claude Code 2.1.332, codex-cli 0.172.0, Windows 11, 2026-11-30. "Probe" = run by this lead in a scratch
dir under the OS temp dir, or by the coordinator (frontier.md, round 1). "Schema" = the tool schema the running agent
exposes (printed verbatim by the agent).

### 4.1 Claude Code

| # | Fact | Source |
|---|---|---|
| C1 | A background `Agent` subagent can run Agent, Skill, advisor, SendMessage (deferred) and EnterWorktree (deferred); no Workflow tool. | frontier probe 1 |
| C2 | `Agent` params: `description`, `prompt`, `subagent_type`, `model`, `effort`, `isolation` (`worktree`, `remote`). No name and no run_in_background param; subagents run in the background and the coordinator gets a completion notification. | schema (this session); docs https://code.claude.com/docs/en/sub-agents ("A background subagent's results reach Claude as a completion notification in a later turn") |
| C3 | `model` accepts `sonnet`, `opus`, `haiku`, `fable`, a full model id, or `inherit`. | docs, sub-agents page |
| C4 | `isolation: "worktree"` runs the subagent in `<repo>/.claude/worktrees/agent-<id>` on branch `worktree-agent-<id>`. Docs: "By default, the copy branches from your default branch rather than the parent session's HEAD" unless `worktree.baseRef` is `"head"`. The frontier probe saw HEAD, but HEAD was the default branch there. Base is therefore not under the coordinator's control. | frontier probe 2; docs https://code.claude.com/docs/en/worktrees |
| C5 | A clean worktree with no new commits may be removed at once; changed ones stay until a sweep older than `cleanupPeriodDays`. | docs, worktrees page |
| C6 | `SendMessage(to: <agent id>, message)` resumes a finished subagent with its context; the resumed agent's cwd was the user's main checkout, not its worktree. | frontier probe 3; schema |
| C7 | `TaskStop(task_id)` stops a running background task or agent. | schema |
| C8 | Subagents can spawn subagents up to three layers below the main conversation. Whether nested agents inherit the worktree cwd: unverified (mitigated, section 7.3). | docs, sub-agents page |
| C9 | `codex exec` runs from Claude Code's Bash. Background Bash commands notify on exit. | frontier probe 6; schema (Bash `run_in_background`) |
| C10 | `claude -p --model <alias|id> --effort <level> --permission-mode dontAsk --allowedTools <...> --output-format json "<prompt>"` runs headless and prints JSON with `session_id`. `--effort` choices: low, medium, high, xhigh, max. `--resume <id>` continues a session. | probe (this lead, haiku, scratch worktree); `claude --help`; docs https://code.claude.com/docs/en/cli-reference |

### 4.2 Codex

| # | Fact | Source |
|---|---|---|
| X1 | In-session tools `collaboration.spawn_agent`, `followup_task`, `send_message`, `wait_agent`, `interrupt_agent`, `list_agents` exist with `multi_agent` on (default) or `multi_agent_v2` enabled. | frontier probe 4 |
| X2 | `spawn_agent` params: `message`, `task_name` (both required; lowercase, digits, underscores), `model`, `reasoning_effort`, `fork_turns` (`all` default, or `none`). No cwd, worktree or sandbox param. `wait_agent(timeout_ms)` 10000..3600000. `followup_task(target, message)`, `interrupt_agent(target)`, `list_agents(path_prefix)`. | schema (probe, codex exec read-only) |
| X3 | A spawned child runs in the parent's cwd and sandbox (it created a file in the parent's workspace). Docs: "Subagents inherit the parent turn's current sandbox and approval settings." | probe; docs https://learn.chatgpt.com/codex/agent-configuration/subagents |
| X4 | Docs name the tools `spawn_agent`, `send_input`, `resume_agent`, `wait_agent`, `close_agent`: names differ by version, so a skill must check its own tool list at Start. | docs https://learn.chatgpt.com/codex/config-file/config-reference |
| X5 | Under `-s workspace-write` the workspace's own `.git` is not writable: `git worktree add -b` failed ("cannot lock ref ... Permission denied"). | probe |
| X6 | A nested `codex exec` inside the sandbox fails ("Could not find home directory"). From PowerShell, `codex` resolves to `codex.ps1`, which execution policy blocks; `codex.cmd` resolves. | probe |
| X7 | `codex exec -C <linked worktree> -s workspace-write`, launched outside a sandbox, wrote and committed in a coordinator-created worktree with the long path; with the 8.3 short path (`C:/Users/NONGTH~1.CUO/...`, from `%TEMP%`) every write was denied. | probe (both) |
| X8 | A spawned child working in an `--add-dir` worktree hit "Access denied" and "dubious ownership" (the Windows sandbox runs as a separate user) and committed only after escalating. | probe |
| X9 | `exec_command` params include `cmd`, `workdir`, `sandbox_permissions` (`use_default` or `require_escalated`), `justification`, `prefix_rule` (reusable approval prefix, only with `require_escalated`), `yield_time_ms` (Windows 10000..30000), `tty`. `write_stdin(session_id, chars, yield_time_ms)`: empty `chars` polls, waiting 5000..300000 ms. | schema (probe) |
| X10 | `codex exec --json` prints `{"type":"thread.started","thread_id":"<uuid>"}` first; `-o <file>` writes the last message; `--worktree` creates a managed worktree at detached HEAD of the current checkout. | probe; frontier probe 5; docs https://learn.chatgpt.com/codex/non-interactive-mode |
| X11 | `codex exec resume <id> "<prompt>"` keeps context and the session's cwd and sandbox ("Codex reuses the session's working directory, workspace roots, and sandbox permissions"). It accepts `-m`, `-c`, `--json`, `-o`, not `-s`. | frontier probe 5; `codex exec resume --help`; docs non-interactive-mode |
| X12 | `codex exec -m <id> -c model_reasoning_effort=<level>`; `~/.codex/models_cache.json` lists models. | frontier probe 7 |
| X13 | `claude -p` from inside a Codex `workspace-write` sandbox hung with no output; unsandboxed run not verified. | frontier probe 6 |
| X14 | A child escalated inside `codex exec` (default approval) and the escalation ran, so `require_escalated` works in exec mode. Whether an interactive coordinator's escalated launch of `codex.cmd exec` prompts once per `prefix_rule`: unverified. | probe |

## 5. Approaches

Decision 1, Codex worker mechanism (the one real fork; options in `.orchestrator-orca/approaches.md`):

- A. Headless `codex exec` for every worker. Own worktree at an exact base, sandboxed commits (X7), SDD inside works;
  every launch and resume is one escalated command (X5, X6).
- B. `spawn_agent` for every worker. Native wait and follow-up, no approvals; but writers share the coordinator's cwd
  and sandbox (X2, X3), cannot commit there (X5) and need escalations in an added dir anyway (X8). Loses isolation.
- C. Hybrid. Writers and every worker that runs checks per A; read-only workers that run no checks (specialists,
  research, advisor fallback) per B. **Chosen (recommended; pending the coordinator's pick):** keeps isolation where
  it matters and keeps native wait for the cheap, frequent workers.

Decision 2, ask protocol: a worker ends its turn with a fixed `ASK` block (chosen) versus a mid-turn message to the
coordinator (rejected: unverified wake on Claude, no child-to-parent channel on Codex).

Decision 3, base and cwd: Claude worker sets its own base and branch (C4, C6); Codex coordinator creates the worktree
at the base (X5, X7).

Decision 4, roster: user entries or a vendor cache only; Claude tiers with no user entry stay empty and run `inherit`.

Decision 5, names: section 7.7. Decision 6, Codex waiting: section 8.5.

Claude worker mechanism needed no fork: background `Agent` + `isolation: "worktree"` + `SendMessage` was settled in the
clarified brief; headless `claude -p` / `claude --bg -w` stays out of the Claude skill except as the Codex skill's outside agent.

## 6. Orca verb map

| Orca mechanic | orchestrator-claude | orchestrator-codex |
|---|---|---|
| `skills get orchestration` (live guide) | Removed. Start step checks the native tools exist (Agent with `isolation`, SendMessage, TaskStop; Bash). | Removed. Start step checks the collaboration tools and `exec_command` `require_escalated`. |
| `agent installed --json` | `claude --version` (self) and `codex --version` (outside agent). | `codex.cmd --version` / `codex --version` (self) and `claude --version`. |
| `run-create`, `run_id` | Removed; the run dir is the run. | Same. |
| `worker-start` writer (`--worktree new-child --base-branch`) | `Agent` with `isolation: "worktree"`, `model`, `effort`, prompt = the brief path; worker runs `git switch -c <run>-<workstream> <base_sha>` first. | Coordinator: `git worktree add -b <run>-<workstream> <wt> <base_sha>` (escalated), then escalated `codex.cmd exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "<read brief at path>"`. |
| `worker-start` read-only (specialist, research, advisor fallback) | `Agent` without isolation (read-only brief). | `spawn_agent` with `fork_turns: "none"`, `task_name`, `model`, `reasoning_effort`. |
| Reviewer / challenger / lens (outside vendor) | Coordinator: `git worktree add --detach <wt> <head_sha>`, then background Bash `codex exec -C <wt> -s workspace-write -o <file> ...`. | Coordinator: `git worktree add --detach <wt> <head_sha>` (escalated), then escalated `claude -p --model <v> --effort <lvl> --permission-mode dontAsk --allowedTools ... --output-format json "<read brief>"` with `workdir` = `<wt>`. |
| Same-vendor fallback reviewer | `Agent` with `isolation: "worktree"`; reviewer runs `git switch --detach <head_sha>` first. | Headless `codex exec` in a coordinator-created detached review worktree. |
| `ask` (worker to coordinator) | Worker ends its turn with the `ASK` block; completion notification wakes the coordinator. | Headless: the `ASK` block is the last message (`-o` file, exec session exit). spawn_agent: the block is the child's final reply (`wait_agent`). |
| `reply` / `send --to dispatch:` | `SendMessage(to: <agent id>)`, opening with the worktree re-entry line. | `codex.cmd exec resume <thread_id> --json -o <file> "<read reply at path>"` (escalated); spawn_agent: `followup_task`. |
| `worker_done` | Worker ends its turn with the `DONE` block and the report file; the notification wakes the coordinator. | Same, via the exec session exit or `wait_agent`. |
| Wake | Task notifications (Agent completion, background Bash exit). | Codex waits in-turn: empty `write_stdin` polls on each exec session (up to 300000 ms each), `wait_agent` for spawned agents. |
| Launch check (`worker-read`, `terminal send --enter`) | Spawn returned an agent id without error; background Bash: read its output file once for a start line. No Enter exception (no terminal). | First poll shows `thread.started` with a `thread_id`; spawn returned an id and `list_agents` lists it. No Enter exception. |
| `worker-show/list` (liveness) | Notification state; `TaskStop` result; worktree `git log` and report file. | Exec session still running or exited; `list_agents`; worktree `git log` and report file. |
| `worker-stop` | `TaskStop(task_id: <agent id>)`. | `interrupt_agent`; headless: stop the exec session (section 8.6). |
| `worker-release` | Nothing to release for finished agents; coordinator removes its own detached review worktrees (`git worktree remove`) once the review closes; lead worktrees stay until the gate. | Same, for all coordinator-created worktrees. |
| `task-create` / `task-list --ready` (DAG) | `state.json` `deps` per workstream; coordinator computes ready ones on each wake and starts up to about 4 in one message. | Same; several escalated launches, one exec session each. |
| `--retry-of`, `--task` | New `Agent` with the Restart block; branch `<run>-<workstream>-retry<n>` from the last commit SHA. | New worktree at the last commit SHA, new `codex exec`. |
| Coordinator-stopped fallback | Removed (no such auto-reply natively); lead brief drops the Orca fallback lines. Replaced by the cwd/base re-entry check. | Removed, same. |
| `dispatch_id`, `task_id`, `run_id` in `state.json` | `handle` (agent id), `mechanism`. | `handle` (thread id or task name), `mechanism`. |

## 7. Design: orchestrator-claude

### 7.1 Files

`skills/orchestrator-claude/SKILL.md` and `references/`: `worker-contracts.md`, `coordinator-checks.md`,
`model-routing.md`, `review-and-parallel.md`, `run-records.md`, `research-and-clarify.md`, `native-mechanics.md`
(new: spawn, follow-up, stop, worktree and Bash recipes, ASK/DONE blocks, platform hazards). Same headings as orca
where the topic is the same, so checks and readers map one to one.

Frontmatter: `name: orchestrator-claude`; description starts "Use when the user or a brief names orchestrator-claude,
asking you to act as its coordinator, or types /orchestrator-claude <task> or /orchestrator-claude resume." plus a
line that a dispatched worker follows its brief.

### 7.2 Coordinator model (unchanged text, adapted references)

Standing orders, gate (plus install scripts), decision classes (advisor tool; fallback brief via a read-only Agent on
the frontier tier), `## Log` template with shell-clock times, sizes, steps 1-8, red flags: copied from orca with Orca
verbs replaced per section 6. "Orca guide overrides" becomes "You answer every worker `ASK` yourself; every writing
worker runs in `isolation: "worktree"`." Standing order 2 extends the say-so to `effort` (the Agent tool sets
`effort` only when a skill asks). Red flags add: "I'll use the Workflow tool to fan out" (never; needs the user's
explicit opt-in), "The resumed worker is still in its worktree" (restate the path), "I'll let the worker start from
wherever its worktree starts" (base SHA check).

### 7.3 Workers

- Every worker is a background `Agent`. Prompt: one line, "Your brief is `<absolute brief path>`. Read it and follow it
  exactly." (Briefs live in the run dir; workers never write there.)
- Writing workers (lead, integrator) use `isolation: "worktree"`. The brief's Start block: (1) `pwd` is under
  `.claude/worktrees/`; (2) `git switch -c <run>-<workstream> <base_sha>`; (3) `git merge-base HEAD <base_sha>` equals
  `git rev-parse <base_sha>`; (4) record the absolute worktree path and branch in the report (`Worktree` field).
- Follow-ups (`SendMessage`) always start with the re-entry line: "Before anything else: cd `<worktree>`; check `pwd`
  is that path and `git branch --show-current` is `<branch>`; if not, stop and reply with an ASK." (C6.)
- Leads paste the same re-entry line plus the Rules block into every implementer prompt (covers C8).
- Worker skill line: "You are a subagent dispatched as a lead. Invoke these skills by name: {{skills}}. This brief is
  your instruction to use them, whatever a subagent clause in using-superpowers says. You are not a coordinator: never
  invoke orchestrator-claude or orchestrator-codex."
- Read-only workers (specialist, advisor fallback, research) run without isolation; reviewers that run checks get a
  worktree (7.5).

### 7.4 Ask and finish blocks (shared by both skills; section 9)

### 7.5 Reviews and outside agent

Outside agent: `codex` (CLI). Layer 0 challenger, layer 3 reviewer and layer 4 lenses: the coordinator creates a
detached review worktree at the reviewed head under `~/.orchestrator-claude/worktrees/<repo-slug>/<name>` and runs
`codex exec -C <wt> -s workspace-write --json -o <run_dir>/reports/<name>.raw.md -m <id> -c model_reasoning_effort=<lvl>
"Your brief is <path>. Read it and follow it exactly."` as a background Bash command; the exit notification wakes it.
(`-o` writes into the run dir from outside the sandbox: the CLI writes it, not the sandboxed agent; to verify in the
paper scenarios; fallback: `-o` into the review worktree's `.orchestrator-claude/`.)

Outside CLI missing (`codex --version` fails), refused, or failing after one restart: a fresh same-vendor reviewer
(Agent, worktree isolation, a different and higher tier when the roster has one) runs the layer; logged and reported
as `reduced coverage: same-vendor review (<reason>)`, never as a cross-model pass.

### 7.6 Waiting, launch check, stall, stop

- The coordinator ends its turn after dispatch; notifications wake it. Never sleep or poll in a loop.
- Launch check: the Agent result carries an agent id and no error; a background Bash outside review shows a
  `thread.started` line in its output file when read once after other writes. Missing: restart once on the same tier.
- Stall: as orca (no activity, no progress across 2 wakes, same failure twice, blocking merge conflict); before calling
  it, check the worktree (`git -C <wt> log -1`, report file). Stop a live stalled agent with `TaskStop`, then retry.

### 7.7 Names

- Run dir `~/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` (no legacy scan).
- Roster `~/.orchestrator-claude/roster.json`.
- Coordinator-created worktrees `~/.orchestrator-claude/worktrees/<repo-slug>/<name>` (never under `%TEMP%`).
- Worker report `.orchestrator-claude/report.md` in the worker's worktree (info/exclude), plus `.orchestrator-claude/ask.md`
  for long ask context.

## 8. Design: orchestrator-codex

### 8.1 Files

Same seven files under `skills/orchestrator-codex/`; frontmatter `name: orchestrator-codex`, description naming it.

### 8.2 Coordinator model

As 7.2, with: no `advisor` tool, so every Hard decision dispatches the `## Advisor-fallback brief` as a `spawn_agent`
child (`fork_turns: "none"`, frontier tier, `medium`) and waits with `wait_agent`; the consult is that child's reply.

### 8.3 Start preflight

1. Tool check: `spawn_agent`, `wait_agent`, `followup_task`, `interrupt_agent`, `list_agents` in your tool list (names
   may differ by version: map by description, log the names used); `exec_command` with `sandbox_permissions`.
2. Shell: on Windows (PowerShell) call `codex.cmd`, not `codex` (X6).
3. Paths: build every path from the home directory (`$HOME`, `$env:USERPROFILE`), never `%TEMP%`; long form only (X7).
4. First escalated command (creating the run worktree root) asks the user's approval with a `justification` and a
   `prefix_rule` (`["git","worktree"]`, `["codex.cmd","exec"]` or `["codex","exec"]`, `["claude","-p"]`). Refused:
   stop and tell the user why the skill needs it; never fall back to writers in the shared workspace.

### 8.4 Workers

- Writers (lead, integrator) and every worker that runs checks: the coordinator creates the worktree at the exact base
  (`git worktree add -b <run>-<workstream> <wt> <base_sha>`; reviewers `--detach <wt> <head_sha>`) and launches
  `codex.cmd exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/last.md -m <id> -c
  model_reasoning_effort=<lvl> "Your brief is <path>. Read it and follow it exactly."` with `require_escalated`.
  Never `--ephemeral` (resume needs the session file). Record `thread_id` from the first JSON line.
- A headless lead is a top-level Codex session: SDD's subagents (`spawn_agent`) inherit its worktree cwd and sandbox (X3).
- Follow-ups and ask replies: write the reply to `<run_dir>/briefs/<name>-reply<n>.md`, then `codex.cmd exec resume
  <thread_id> --json -o <wt>/.orchestrator-codex/last.md "Read <reply path> and follow it."` (escalated). Cwd is kept
  (X11), but the reply still opens with the re-entry line.
- Read-only workers that run no checks: `spawn_agent` (`fork_turns: "none"`, `task_name` `<run>_<role>`, `model`,
  `reasoning_effort`), message = the brief path line; follow-ups via `followup_task`.
- The brief has no base-switch step (the coordinator set the base); the Start block still checks merge-base and `pwd`.

### 8.5 Waiting

The coordinator does not end its turn while workers run (Codex has no wake). After launching, it polls each exec
session with an empty `write_stdin` (`yield_time_ms` up to 300000) and waits on spawned agents with `wait_agent`
(up to 3600000). Each poll result is the worker's live output; on exit it reads the `-o` file. Between polls it does
its other work (logs, state). No wrapper scripts, no `sleep` loops in the shell.

### 8.6 Launch check, stall, stop

- Launch check: the first poll shows `thread.started`; else restart once.
- Stop a headless worker: launch with `tty: true` and send Ctrl-C (`\u0003`) via `write_stdin`; confirm the session
  exited. (Unverified: section 11.) Spawned agents: `interrupt_agent`.
- After a context compaction, exec session ids may be lost; the worker's `thread_id`, worktree and `last.md` are in
  `state.json`, so the coordinator resumes from those (section 9.4).

### 8.7 Outside agent

`claude -p` with `--model <roster value> --effort <lvl> --permission-mode dontAsk --allowedTools Read Grep Glob Bash
--output-format json "<read brief at path>"`, `workdir` = the review worktree, `require_escalated` (X13). Missing,
refused or failing after one restart: same-vendor fallback reviewer (headless `codex exec` in a review worktree, a
different higher tier when the roster has one), logged `reduced coverage: same-vendor review (<reason>)`.

### 8.8 Names

As 7.7 with `orchestrator-codex` / `.orchestrator-codex/`.

## 9. Shared contracts (both skills, each carries its own copy)

### 9.1 ASK block

A worker that needs the coordinator writes long context to `.orchestrator-<vendor>/ask.md`, then ends its turn with a
final message that starts exactly:

```text
ASK
Question: <one paragraph>
Recommendation: <yours>
Context file: <absolute path or none>
Parked: <items parked meanwhile, or none>
Worktree: <absolute path> Branch: <branch> Head: <full SHA>
```

It ends its turn only when nothing unblocked remains; gate items are asked the same way and parked. Approvals are
written "approved" only next to the coordinator's reply id (`reply-<n>`, from the reply file name).

### 9.2 DONE block and report

The report file holds the orca Finish fields in order, with `Worktree` added after `Branch`: Status; Branch;
Worktree; head SHA; Base; Verification; Unverified; Failed or skipped; Also changed; Decisions; Result; Open risks.
The worker's final message starts with `DONE <status>` and repeats the report. Status maps as before
(done, done_with_concerns, blocked, failed).

### 9.3 Validation

Orca's `## Validating a report` with: report path `.orchestrator-<vendor>/report.md`; head check `git -C <worktree>
rev-parse HEAD`; porcelain may list only `.orchestrator-<vendor>/`; "send the worker back" = SendMessage /
`codex exec resume` with a fix-up file. No layer 3: coordinator re-runs `Verify with:` in the worker's worktree.

### 9.4 Run records and resume

`state.json`:

```json
{"repo": "", "task": "", "user_language": "", "phase": "recon|clarify|dispatch|review|integrate|gate|done",
 "size": "trivial|small|standard|large|research", "base_sha": "",
 "workstreams": [{"name": "", "mechanism": "", "handle": "", "agent": "", "model": "", "effort": "",
   "branch": "", "worktree": "", "base_ref": "", "deps": [], "head_sha": "",
   "status": "pending|running|asking|done|failed|parked", "review_waves": 0}],
 "reviews": [{"name": "", "mechanism": "", "handle": "", "of": "", "worktree": "",
   "status": "running|done|unavailable|reduced", "workstream": "", "fixed_by": ""}],
 "pending_gates": [{"item": "", "asked_at": ""}], "updated_at": ""}
```

`mechanism`: `agent` | `bash-codex` (Claude) / `codex-exec` | `spawn` | `claude-p` (Codex). `handle`: agent id,
thread id or task name. Resume (new session or after compaction): find runs with `phase != "done"` under the skill's
run root; per workstream, check the worktree (`git log -1`, report file, `last.md`); a report present means validate;
running and reachable (Claude: SendMessage to a same-session agent id; Codex: `codex exec resume <thread_id>`, which
survives sessions) means ask it for status with the re-entry line; unreachable with no report means a Hard decision
(no second agent on the same worktree until the old one is confirmed gone; restart from its last commit). Spawned
Codex children and Claude subagents of a dead session are gone; their worktrees remain.

### 9.5 Model routing

Tiers, roles, effort policy (`medium`/`high` only; frontier always `medium`), escalation and vendor rule as orca.
Roster per skill, same schema; agents are `claude` and `codex`. Fill rule: user entries win; Codex tiers from
`~/.codex/models_cache.json` (orca's rule); Claude has no checkable cache, so without user entries its tiers stay
empty and workers run on `inherit` (Agent) or omit `--model` (claude -p), logged `model: agent default`. Tier values
are passed verbatim: `Agent.model` (alias or id, C3), `claude -p --model`, `codex exec -m`, `spawn_agent.model`.
No ids, aliases-to-tier mappings or model families written in the skills.

### 9.6 DAG

Preconditions as orca. The coordinator writes `deps` into `state.json` and a `contract-base.txt` with the frozen
contract head; on each wake (Claude) or poll round (Codex) it starts every ready workstream, at most about 4 running.

### 9.7 Research and clarify

As orca. Repo-answerable questions go to read-only workers (Claude: Explore/general Agent; Codex: spawn_agent);
docs facts to a web-search worker that returns URLs; judgement to `ask-chatgpt` (one driver).

## 10. Tests and docs

- `tests/orchestrator-claude/check.sh`, `tests/orchestrator-codex/check.sh`: orca's checks adapted (exists,
  frontmatter, links, budget, english, no_heredoc, gate, routing, portable, contracts, research, review, records,
  skill_body, coordinator, audit_rules), `orca_live` replaced by `native` (platform required strings, sections 7-8),
  plus `zero_orca` (case-insensitive `orca` anywhere in the skill files, `orchestration skill`, `worker-start`,
  `dispatch_id`, `dispatch:`, `task-create`, `run-create`) and `self_contained` (no path into `skills/orchestrator-`
  or the sibling's folder; no `../`), and `readme` (both skills documented in all three READMEs).
- `tests/orchestrator-<vendor>/mutation.sh`: copies the skill (and README set) to a temp dir, plants each forbidden
  string and removes each new required string one at a time, and asserts `check.sh` fails each time; output saved as
  `tests/orchestrator-<vendor>/results/mutation.txt`.
- `scenarios.md` per skill: trivial run; standard run with an ask and spec approval; resume after compaction;
  outside-vendor CLI missing; plus report missing evidence, gate item, resumed-worker cwd hazard (Claude) /
  escalation refused (Codex), large DAG.
- READMEs: a section per skill (what, setup, quick start, troubleshooting) and a "which orchestrator" table, in
  all three languages; README.md keeps the two effort sentences the orca check needs.

## 11. Unverified and open risks

- Claude isolation base (C4): designed around; one probe planned after the spec commit to record which base this
  version uses.
- Nested Claude subagents' cwd (C8): mitigated by the re-entry line in implementer prompts.
- Interactive Codex coordinator: one approval per `prefix_rule` for escalated launches (X14) not exercised end to end.
- `claude -p` launched escalated from Codex (X13): not run.
- Stopping a headless `codex exec` with Ctrl-C through `write_stdin` with `tty: true`: not run.
- `codex exec -o` writing into the run dir while the agent's sandbox is the worktree: the CLI writes it (not the
  sandboxed agent); not run.
- Claude Code's worktree sweep (C5) may remove a lead's worktree after `cleanupPeriodDays`; branches are in the
  common `.git`, so the result branch is expected to survive (not verified); the final report names branches, not
  only worktree paths.
- Tool names drift across Codex versions (X4); the Start check maps by description.
