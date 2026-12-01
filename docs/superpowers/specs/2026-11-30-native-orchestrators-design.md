# Design: `orchestrator-claude` and `orchestrator-codex` (native coordinators)

> **Historical record (2026-11-30), not the current rules.** The live rules are in `skills/orchestrator-claude/`, `skills/orchestrator-codex/` and `status.md`; where this spec differs, the skill wins. Read it for the probe log (section 4) and the open risks (section 11). Changed since: layer 3 has at most 1 fix wave and no fresh re-review (`44ff30e`). Also changed in `7cebc76`: brainstorming runs once, only to write a standard workstream's first spec; the new `attempt` is written to `state.json` before a send or launch; `pause` is checked on every wake and send; `reviews` entries carry `attempt`; the Restart block carries an open ASK with its answer; accepted fixes are re-read at the result tip before the gate; cleanup archives ignored non-cache files before `git worktree remove`; a chained named wave counts toward the reviewed workstream's `review_waves`.

Date: 2026-11-30. Author: lead worker `native-orchestrators`. Status: approved by the coordinator at 476f98b (reply to msg_4aa994ea7478), with its five ruled amendments applied; synced to review wave 1 (C13, cleanup and resume, effort, launcher, check-runner acceptance).
Binding input: the run's clarified brief, `frontier.md`, `decisions.md` and the coordinator's ruling on approaches
(reply to `msg_800070c7d65a`, file `briefs/lead-native-orchestrators-ruling-approaches.md` in the coordinator's run dir).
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
- Checks (`tests/orchestrator-<vendor>/check.sh`) that guard structure, budget, portability, required strings and
  zero Orca strings; each new check proven to fail on a planted or removed string.
- README sections (en, vi, zh-CN) that tell a user which of the three orchestrators to pick and how to set each up.

Non-goals
- Changing `orchestrator-orca` or its tests (byte-for-byte unchanged).
- A shared library or generator between the three skills (duplication accepted; checks guard drift).
- Agent teams, the Claude `Workflow` tool, cloud or remote sessions.
- Live end-to-end coordinator runs of the new skills in this workstream (paper scenarios only; section 11).

Anti-goals
- A native skill that silently degrades isolation (writers sharing the user's checkout) when a mechanism fails.
- A coordinator that writes product code, or a worker that acts as a coordinator.
- Cross-vendor coverage reported as a pass when it was a same-vendor fallback.
- Hidden polling scripts or wrapper daemons that hide worker state from the coordinator.
- Any standing permission proposed by the skill (it proposes none), or any sandbox-bypass flag.

## 3. Constraints

- Skills are Markdown only (`SKILL.md` + `references/*.md`); budgets as orca: `SKILL.md` <= 1300 words, each
  reference <= 1200 words (more references allowed).
- No hard-coded model ids (portable rule); no fixed user language; no heredocs in fenced code; no POSIX-only `|| echo`.
- Commands in the skills run from PowerShell (Windows) and bash/zsh (macOS): single command lines, the prompt as an
  argument naming a file (no stdin redirection), absolute paths.
- Tests: bash 3.2 / BSD tools (perl allowed, as in the orca check).
- Gate unchanged, plus: `install.sh` / `install.ps1` are the user's to run; persisting an escalation rule is the user's.
  The coordinator runs an approved command only for run work (push, PR, merge, a worker's shared-state action);
  user-owned actions (install scripts, persisted rules or permissions, global config, credentials) go to the user as
  exact commands.

## 4. Verified platform facts

Versions: Claude Code 2.1.332, codex-cli 0.172.0, Windows 11 Pro, 2026-11-30. "Probe" = run by this lead in a scratch
repo under the OS temp dir, or in this run's own worktree and the probe worktrees it created and removed; "frontier" =
coordinator probes (frontier.md, round 1). "Schema" = the tool schema the running agent exposes, printed verbatim.
macOS: nothing below was probed on macOS (unverified there).

### 4.1 Claude Code

| # | Fact | Source |
|---|---|---|
| C1 | A background `Agent` subagent can run Agent, Skill, advisor, SendMessage (deferred) and EnterWorktree (deferred); no Workflow tool. | frontier 1 |
| C2 | `Agent` params: `description`, `prompt`, `subagent_type`, `model`, `effort`, `isolation` (`worktree`, `remote`). No name and no run_in_background param. The spawn returns an agent id at once; subagents run in the background and the coordinator gets a completion notification (with `worktreePath` and the original `worktreeBranch` when the worktree is kept). | schema; probes A-D; docs https://code.claude.com/docs/en/sub-agents ("A background subagent's results reach Claude as a completion notification in a later turn") |
| C3 | Docs: `model` accepts `sonnet`, `opus`, `haiku`, `fable`, a full model id, or `inherit`. This session's Agent schema lists only `sonnet`, `opus`, `haiku`, `fable` (an enum), so a full id may be rejected. | docs, sub-agents page; schema |
| C4 | Isolation worktree location and base: `<main checkout>/.claude/worktrees/agent-<id>` on branch `worktree-agent-<id>`, even when the coordinator runs in a linked worktree; it started at the default branch tip (`d99e306`), not the coordinator's HEAD (`a8826d6`). Docs: "By default, the copy branches from your default branch rather than the parent session's HEAD" (`worktree.baseRef: "head"` changes it). | probes A, B (2026-11-30, coordinator HEAD a8826d6 ahead of main d99e306); docs https://code.claude.com/docs/en/worktrees |
| C5 | Lifecycle: a worker that ended its turn after writing only an info/exclude-d file (early ASK) lost its worktree at once (removed with its branch). A worker that committed (probe B: a commit on its switched branch; probe D: `git switch -c <b> <base>` then `git commit --allow-empty`) kept its worktree; the ignored `ask.md` was still there. Docs: clean status and no new commits means immediate removal; changed worktrees stay until a sweep older than `cleanupPeriodDays`. | probes A, B, D; docs, worktrees page |
| C6 | Resume: `SendMessage(to: <agent id>)` resumes a finished subagent with context (codewords recalled in A, B, D). Resume cwd is the worker's worktree when it still exists (B, D); when it was removed, cwd is the coordinator's checkout (A, and the confounded frontier 3). | probes A, B, D; frontier 3 |
| C7 | A subagent without isolation starts in the coordinator's cwd, and `cd` does not persist between its Bash calls (each call starts back in the coordinator's checkout), even for a worktree inside the working directory. | probe C |
| C8 | `TaskStop(task_id)` stops a running background agent or task. | schema |
| C9 | Subagents can spawn subagents up to three layers below the main conversation. Nested agents' cwd: not probed (mitigated, 7.3). | docs, sub-agents page |
| C10 | `codex exec` runs from Claude Code's Bash; background Bash commands notify on exit. | frontier 6; schema |
| C12 | Restricting the AVAILABLE tools of a headless reviewer: `claude -p --model haiku --effort medium --tools "Read,Grep,Glob" --strict-mcp-config --disable-slash-commands --permission-mode dontAsk --allowedTools Read Grep Glob --output-format json "<prompt>"` asked to list its tools and to create a file by any means (in its cwd and by absolute path). Effective tool list it reported: `Glob`, `Grep`, `Read`, `advisor` (no Bash, Edit, Write, MCP, plugin or skill tools); neither file appeared; `permission_denials` empty. `--allowedTools` alone only grants permissions; `--tools` sets the built-in set (`""` none, names), `--strict-mcp-config` ignores MCP configs other than `--mcp-config`, `--disable-slash-commands` disables skills and commands. | probe (2026-11-30, from Claude Code's Bash, not from Codex); `claude --help` |
| C11 | `claude -p --model <alias|id> --effort <level> --permission-mode dontAsk --allowedTools <...> --output-format json "<prompt>"` runs headless and prints JSON with `session_id`. `--effort`: low, medium, high, xhigh, max. `-r/--resume <id>` continues a session. | probe (haiku, scratch worktree); `claude --help`; docs https://code.claude.com/docs/en/cli-reference |
| C13 | `claude -p --safe-mode` and hooks (claude 2.1.332): a project `SessionStart` hook fired without `--safe-mode` and did not fire with it; with the full restriction flags of C12, both runs reported the tools `Glob`, `Grep`, `Read`, `advisor`, so `--safe-mode` leaves the tool set unchanged. Per `claude --help` (not probed), `--safe-mode` also disables user hooks, installed plugins, CLAUDE.md, skills and MCP, while admin-managed (policy) settings and managed-plugin hooks still apply. `--bare` is not used: it drops OAuth and accepts only `ANTHROPIC_API_KEY` or an `apiKeyHelper`, which makes the outside agent unavailable for subscription users. | probe (2026-11-30, from Claude Code's Bash, not from Codex); `claude --help` |

### 4.2 Codex

| # | Fact | Source |
|---|---|---|
| X1 | In-session tools `collaboration.spawn_agent`, `followup_task`, `send_message`, `wait_agent`, `interrupt_agent`, `list_agents` exist (`multi_agent` on by default; also with `multi_agent_v2`). | frontier 4 |
| X2 | `spawn_agent` params: `message`, `task_name` (required; lowercase, digits, underscores), `model`, `reasoning_effort`, `fork_turns` (`all` default, or `none`). No cwd, worktree or sandbox param. `wait_agent(timeout_ms)` 10000..3600000. `followup_task(target, message)`, `interrupt_agent(target)`, `list_agents(path_prefix)`. | schema (probe) |
| X3 | A spawned child runs in the parent's cwd and sandbox (it wrote a file into the parent's workspace). Docs: "Subagents inherit the parent turn's current sandbox and approval settings." A `followup_task` reached the finished child (context retention not cleanly shown: the codeword probe was refused by the model). | probes; docs https://learn.chatgpt.com/codex/agent-configuration/subagents |
| X4 | Docs name the tools `spawn_agent`, `send_input`, `resume_agent`, `wait_agent`, `close_agent`; names differ by version, so the skill checks its own tool list at Start. | docs https://learn.chatgpt.com/codex/config-file/config-reference |
| X5 | Under `-s workspace-write` the workspace's own `.git` is not writable: `git worktree add -b` failed ("cannot lock ref ... Permission denied"). | probe |
| X6 | A nested `codex exec` run inside the sandbox fails ("Could not find home directory"). | probe |
| X7 | `codex exec -C <linked worktree> -s workspace-write`, started outside a sandbox, wrote and committed in a coordinator-created worktree. | probe |
| X8 | An escalated nested launch works: inside `codex exec -s workspace-write`, `exec_command` with `sandbox_permissions: "require_escalated"`, a justification and `prefix_rule ["codex.cmd","exec"]` ran `codex.cmd exec -C <worktree> -s workspace-write --json "..."`; escalation was granted (exec mode), the first JSON line was `thread.started` with a `thread_id`, exit 0, and the child's cwd was the worktree. In an interactive coordinator the approval is a user prompt: not exercised. | probe (2026-11-30) |
| X9 | `exec_command` params include `cmd`, `workdir`, `sandbox_permissions` (`use_default`, `require_escalated`), `justification`, `prefix_rule` (reusable approval prefix; only with `require_escalated`), `yield_time_ms` (Windows 10000..30000), `tty`. `write_stdin(session_id, chars, yield_time_ms)`: empty `chars` polls, waiting 5000..300000 ms. | schema (probe) |
| X10 | `codex exec --json` first prints `{"type":"thread.started","thread_id":"<uuid>"}`; `-o <file>` writes the last message; `--worktree` makes a managed worktree at detached HEAD of the current checkout (not used: no base control). | probes; frontier 5; docs https://learn.chatgpt.com/codex/non-interactive-mode |
| X11 | `codex exec resume <id> "<prompt>"` keeps context and the session's cwd and sandbox ("Codex reuses the session's working directory, workspace roots, and sandbox permissions"); accepts `-m`, `-c`, `--json`, `-o`, not `-s`. | frontier 5; `codex exec resume --help`; docs non-interactive-mode |
| X12 | `codex exec -m <id> -c model_reasoning_effort=<level>`; `~/.codex/models_cache.json` lists models. | frontier 7 |
| X13 | `claude -p` from inside a Codex `workspace-write` sandbox hung with no output; the escalated form was not run. | frontier 6 |
| X15 | Coordinator sandbox, run records: from a `workspace-write` session rooted at a scratch repo, a write to a directory outside the workspace and outside the OS temp dir was denied ("Access to the path ... is denied"); with `--add-dir <that dir>` the same write succeeded. Writes under `%TEMP%` succeeded without `--add-dir` (temp is writable by default), so a temp location proves nothing. Interactive `codex` also takes `--add-dir <DIR>` ("Additional directories that should be writable alongside the primary workspace"). | probe (2026-11-30); `codex --help` |
| X16 | Coordinator sandbox, git: `git -C <worktree outside the workspace> rev-parse HEAD` and `status --porcelain` fail ("detected dubious ownership", sandbox user `CodexSandboxOffline`), with or without `--add-dir`. From the coordinator's own checkout, `git rev-parse <worker branch>` and `git log -1 --format=%H <branch>` return the worker's head (worktree branches share the common `.git`). | probe (2026-11-30) |
| X17 | `request_user_input_async(questions[{title, options}])` "returns immediately without ending the turn or waiting for a reply; any reply arrives asynchronously as a new user message". `request_user_input` waits but "is only available in Plan mode". Delivery of the async reply during a long polling turn: not probed. | schema (probe, codex exec read-only) |
| X18 | From the sandboxed coordinator, `git -c safe.directory=<wt> -C <wt> --no-optional-locks status --porcelain`, `rev-parse HEAD`, `log -1` and `diff --stat` on a worktree outside the workspace all exit 0 with correct output (head matched an unsandboxed read). Each prints "warning: unable to access '<home>/.config/git/ignore': Permission denied": the user's global excludes file is unreadable in the sandbox, so files ignored only there can show as untracked (extra porcelain lines, never hidden changes). | probe (2026-11-30) |
| X14 | Orphan: a headless worker launched escalated (10 s yield) whose parent `codex exec` session then ended without polling never finished: its `-o` file was created empty at launch and was still empty 100 s later (the task needed about 50 s). Treat a headless worker as dying with the coordinator session that launched it. | probe |

### 4.3 Windows notes (macOS unverified)

- W1. Paths: the sandbox denied every write under an 8.3 short path (`C:/Users/NONGTH~1.CUO/...`, which `%TEMP%`
  yields) and allowed the same worktree by its long path. Build paths from the home directory, never `%TEMP%`.
- W2. Codex's shell on Windows is PowerShell; `codex` resolves to `codex.ps1`, blocked by execution policy;
  `codex.cmd` works.
- W3. The Windows sandbox runs commands as a separate user (`CodexSandboxOffline`); git in a worktree outside the
  workspace failed with "dubious ownership" for a spawned child. Workers therefore run as their own `codex exec -C <wt>`
  session (X7), never as spawned children writing into another directory.
- W4. Plain `git worktree remove <wt>` (git 2.55.0.windows.5, controller probe): succeeds when the only extra files are
  ignored through `<git common dir>/info/exclude`; exits 128 ("contains modified or untracked files, use --force") when
  an untracked, non-ignored file is present; succeeds on a clean worktree. Cleanup therefore uses plain remove, never
  `--force` (9.4).

### 4.4 Probe log (lead, 2026-11-30)

| Probe | Setup | Result |
|---|---|---|
| A | Agent haiku, `isolation: "worktree"`; wrote only `.orchestrator-claude/ask.md` (excluded); ended with ASK; then SendMessage | worktree and branch removed at turn end; resume cwd = coordinator checkout; context kept |
| B | same; `git switch -c probe-native-b d99e306`, one commit; then SendMessage | worktree kept; resume cwd = worktree, branch `probe-native-b`; context kept |
| C | Agent haiku, no isolation; coordinator-created worktree inside the working dir; `cd` in one call, `pwd` in the next | `cd` does not persist; every call starts in the coordinator's checkout |
| D | as A, but `git switch -c <b> <base>` + `git commit --allow-empty -m start` first; then SendMessage | worktree kept with `ask.md`; resume cwd = worktree; context kept |
| Base | A and B started while coordinator HEAD = `a8826d6`, default branch `main` = `d99e306` | both worktrees at `d99e306` |
| Codex spawn | `spawn_agent` child writing, in parent workspace and in an `--add-dir` worktree | writes in parent cwd; worktree outside: access denied, dubious ownership, escalated to commit |
| Codex nested | sandboxed nested `codex`/`codex.cmd`; then escalated `codex.cmd exec -C <wt> -s workspace-write --json` | sandboxed: fails; escalated: runs, `thread.started`, exit 0 |
| Codex orphan | escalated headless launch with 10 s yield; parent session ends | `-o` file empty at launch and 100 s later: worker did not finish |
| Codex run root | sandboxed write to a dir outside workspace and temp; again with `--add-dir` | denied; with `--add-dir`: written |
| Codex git outside | sandboxed `git -C <outside worktree>` vs `git rev-parse <branch>` in own checkout | dubious ownership; branch head read fine |
| Codex ask tools | schema of `request_user_input(_async)` | async returns without ending the turn |
| Codex safe.directory | sandboxed `git -c safe.directory=<wt> -C <wt> --no-optional-locks` status, rev-parse, log, diff | all exit 0, correct; global ignore file unreadable (warning) |
| Safe mode (C13) | `claude -p` with a project `SessionStart` hook, with and without `--safe-mode`, with the C12 flags; the tool list asked in both | hook fired only without `--safe-mode`; tools `Glob`, `Grep`, `Read`, `advisor` in both |
| Worktree remove (W4) | plain `git worktree remove` with info/exclude-ignored extras, an untracked non-ignored file, and a clean tree | succeeds, exit 128 (needs `--force`), succeeds |

All probe worktrees and branches were removed after the probes (run-created).

## 5. Approaches (ruled by the coordinator, reply to msg_800070c7d65a)

Decision 1, Codex worker mechanism:
- A. Headless `codex exec` for every worker: own worktree at an exact base, sandboxed commits (X7), SDD inside works;
  every launch and resume is one escalated command (X5, X6, X8).
- B. `spawn_agent` for every worker: native wait and follow-up, no approvals; writers would share the coordinator's
  cwd and sandbox (X2, X3), cannot commit there (X5) and fail in another directory (W3). Loses isolation.
- **C. Hybrid (approved):** writers and every worker that runs checks per A; read-only workers that run no checks
  (specialists, research) per B. (orchestrator-codex has no advisor, 8.2.)

Decision 2, ask protocol: **a worker ends its turn with a fixed `ASK` block (approved)**; rejected: a mid-turn message
to the coordinator (unverified wake on Claude, no child-to-parent channel on Codex).

Decision 3, base and cwd (approved with condition 1, closed here): the coordinator ruled that Claude moves to
coordinator-created worktrees if an early ASK can lose the worktree. Probe A showed it can; probe C showed the
coordinator-created alternative is worse on Claude (a non-isolated subagent's `cd` never persists, so one bare command
lands in the user's checkout); probe D showed a start commit keeps the isolation worktree. **Design: Claude writers
keep `isolation: "worktree"` and their Start block makes the branch and an empty start commit before any other action,
including an early ASK.** The coordinator accepted this deviation (layer-0 wave-1 ruling, reply to msg_dbdd5048793d)
with two conditions, both in the Start block (7.3): an identity check before `git switch` (the toplevel is not the
user's checkout and is under the isolation-worktree location) and fail closed (any failed Start step: write nothing
else, end with an ASK naming the failure; the coordinator dispatches a fresh worker and never resumes that one).
Codex: the coordinator creates every worker worktree at the exact base.

Decision 4, roster (approved with condition 5): section 9.5. Decision 5, names: 7.7 and 8.9. Decision 6, Codex
waiting (approved with condition 3): 8.5 and 9.4.

The Claude worker mechanism needed no fork: background `Agent` + `isolation: "worktree"` + `SendMessage` was settled in
the clarified brief; headless `claude -p` appears only as the Codex skill's outside agent.

## 6. Orca verb map

| Orca mechanic | orchestrator-claude | orchestrator-codex |
|---|---|---|
| `skills get orchestration` (live guide) | Removed. Start checks the native tools: Agent with `isolation`, SendMessage, TaskStop, Bash with background runs. | Removed. Start preflight (8.3) checks the collaboration tools, `exec_command` escalation, and runs a real escalated no-op launch. |
| `agent installed --json` | `claude --version` (self), `codex --version` (outside agent). | `<codex> --version` (self; `<codex>` is `codex.cmd` on Windows, `codex` elsewhere, 8.3 item 2); `claude --version`. |
| `run-create`, `run_id` | Removed; the run dir is the run. | Same. |
| `worker-start` writer (`--worktree new-child --base-branch`) | `Agent` with `isolation: "worktree"`, `model`, `effort`, prompt naming the brief path; the worker's Start block: identity check, `git switch -c <run>-<workstream> <base_sha>`, `git commit --allow-empty -m "start <workstream>"`, checks; fail closed (7.3). | Coordinator: escalated `git worktree add -b <run>-<workstream> <wt> <base_sha>`, then escalated `<codex> exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "<read brief at path>"`. |
| `worker-start` read-only, no checks (specialist, research; Claude also its advisor fallback) | `Agent` without isolation (read-only brief; reads by absolute path; reply-only finish; porcelain of the user's checkout checked before and after, 7.3). | `spawn_agent` with `fork_turns: "none"`, a normalized unique `task_name` (8.4), `model`, `reasoning_effort`; reply-only finish. |
| Reviewer, challenger, lens (outside vendor) | Coordinator: `git worktree add --detach <wt> <head_sha>`, then background Bash `codex exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-claude/last.md ...` (writes confined to `<wt>`; the event stream is the background command's stdout). | Coordinator: escalated `git worktree add --detach <wt> <head_sha>`, then escalated `claude -p --safe-mode ...` with read tools only and `workdir` = `<wt>`; a check-runner runs the brief's checks at the reviewed SHA (8.7, 8.8). |
| Same-vendor fallback reviewer | `Agent` with `isolation: "worktree"`; Start block: identity check, `git switch --detach <head_sha>`, no start commit; the report is its final reply (7.5). | Headless `codex exec` in a coordinator-created detached review worktree. |
| `ask` | Worker commits unblocked work, then ends its turn with the `ASK` block; the completion notification wakes the coordinator. | Headless: the `ASK` block is the last message (`-o` file) when the exec session exits. Spawned: the child's final reply (`wait_agent`). |
| `reply` / `send --to dispatch:` | `SendMessage(to: <agent id>)` opening with the re-entry line. | Escalated `<codex> exec resume <thread_id> --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "<read reply at path>"` (no `-s`); spawned: `followup_task`. |
| `worker_done` | Worker ends its turn with the `DONE` block and a complete report file. | Same, via the exec session exit or `wait_agent`. |
| Orca escalation "stopped without reporting" | A turn that ends with neither an `ASK` block nor a complete report (9.3). | Same. |
| Wake | Task notifications (Agent completion, background Bash exit). The coordinator ends its turn. | No wake: the coordinator stays in its turn, polling exec sessions with empty `write_stdin` and `wait_agent` (8.5). |
| Launch check (`worker-read`, `terminal send --enter`) | The spawn returned an agent id without error; a background outside review shows `thread.started` in the background command's output (its stdout) when read once after other writes. No Enter exception (no terminal input exists). | The launch call's own returned output (the yield) shows `thread.started`, else the first poll; a spawned child is listed by `list_agents`. No Enter exception. |
| `worker-show` / `worker-list` (liveness) | Notification state; worktree `git log -1`, report file, `ask.md`. | Exec session running or exited; `list_agents`; `git log -1 <branch>` from the coordinator's own checkout (X16), or the X18 `safe.directory` form; report file and `last.md` read by path. |
| `worker-stop` | `TaskStop(task_id: <agent id>)`. | Spawned: `interrupt_agent`. Headless: Ctrl-C through `write_stdin` on a `tty: true` session (unverified, 11). |
| `worker-release` | Nothing to stop for finished agents. Cleanup (9.4): after the terminal review closed and every worker's exit is confirmed, the coordinator archives each worktree's artifacts and runs plain `git worktree remove` (never `--force`) for the lead, integrator and any leftover review worktrees it created; a refused (dirty) one is kept and reported. | Same, for every coordinator-created worktree (escalated). |
| `task-create` / `task-list --ready` (DAG) | `deps` per workstream in `state.json`; the coordinator starts every ready one on each wake, up to about 4 running, several Agent calls in one message. | Same; one escalated launch and exec session per started workstream. |
| `--retry-of`, `--task` | New `Agent` with the Restart block; branch `<run>-<workstream>-retry<n>` from the last commit SHA. | New worktree at the last commit SHA, new `<codex> exec`. |
| Coordinator-stopped fallback | Removed: no such auto-reply exists natively; the lead brief drops those lines. | Removed, same. |
| `dispatch_id`, `task_id`, `run_id` in `state.json` | `handle` (agent id) and `mechanism`. | `handle` (thread id or task name) and `mechanism`. |

## 7. Design: orchestrator-claude

### 7.1 Files

`skills/orchestrator-claude/SKILL.md` and `references/`: `worker-contracts.md`, `coordinator-checks.md`,
`model-routing.md`, `review-and-parallel.md`, `run-records.md`, `research-and-clarify.md`, and the new
`native-mechanics.md` (spawn, follow-up, stop, worktree and Bash recipes, Start and re-entry blocks, ASK/DONE blocks,
lifetime rules, platform notes). Same headings as orca where the topic is the same.

Frontmatter: `name: orchestrator-claude`; description: "Use when the user or a brief names orchestrator-claude, asking
you to act as its coordinator, or types /orchestrator-claude <task> or /orchestrator-claude resume. A dispatched
worker whose brief does not ask for that follows its brief." The body's first line: a subagent with a brief follows
its brief and never acts as a coordinator.

### 7.2 Coordinator model

The decision classes, layer 0 and advisor rules follow the orca update of 2026-11-30 (orca commits `b768ba9`,
`3092f9b`; user-directed, approved by the coordinator in its message of 01:45), ported in section 9.7.

Standing orders, gate (plus install scripts and persisting escalation rules), decision classes (the `advisor` tool;
fallback brief via a read-only Agent on the frontier tier), `## Log` with shell-clock times, sizes, steps 1-8 and red
flags are copied from orca with Orca verbs replaced per section 6. "Orca guide overrides" becomes "You answer every
worker `ASK` yourself; every writing worker runs in `isolation: "worktree"`." Standing order 2 extends the say-so to
`effort` (the Agent tool sets `effort` only when a skill asks). Red flags add: "I'll fan out with the Workflow tool"
(never; it needs the user's explicit opt-in), "The resumed worker is still in its worktree" (restate the path), "The
worktree starts where I am" (it starts at the default branch; the worker switches to the base SHA).

### 7.3 Workers

- Every worker is a background `Agent`. Prompt: "Your brief is `<absolute brief path>`. Read it and follow it
  exactly." Briefs live in the run dir; workers never write there.
- Writers (lead, integrator) use `isolation: "worktree"`. Their Start block runs before anything else (an early ASK
  included), each step checked:
  1. Identity check: `git rev-parse --show-toplevel` is not the user's checkout (the coordinator's cwd; the brief names
     it) and is under `<main checkout>/.claude/worktrees/`, where the main checkout is the parent of `git rev-parse
     --git-common-dir` (the brief names it too). The two differ when the coordinator runs in a linked worktree (C4).
  2. `git switch -c <branch> <base_sha>`.
  3. `git commit --allow-empty -m "start <workstream>"` (keeps the worktree alive, C5).
  4. `git merge-base HEAD <base_sha>` equals `git rev-parse <base_sha>`.
  5. Record `pwd` and the branch as the report's `Worktree` and `Branch` fields.

  Fail closed: if any step fails, the worker writes nothing else and ends its turn with an ASK naming the failed step
  and its output. The coordinator dispatches a fresh worker and never resumes that one. The start commit is the lead's
  own commit; reviewers ignore empty commits.
- Every SendMessage to a worker with a worktree opens with the re-entry line (a reply-only worker has none: the reply
  recipe states that path explicitly, wave-2 task 2): "Before anything else: run `pwd` and `git branch
  --show-current`; they must be `<worktree>` and `<branch>`. If not, do nothing else and reply with an ASK." (C6.)
- Leads paste the worktree path, the re-entry check and the Rules block into every implementer prompt (C9 not probed).
- Lead skill line: "You are a subagent dispatched as a lead. Invoke these skills by name: {{skills}}. This brief is your
  instruction to use them, whatever a subagent clause in using-superpowers says. You are not a coordinator: never invoke
  orchestrator-claude or orchestrator-codex."
- Read-only workers that run no checks (specialist, research, advisor fallback): no isolation, so they start in the
  user's checkout (C7). They read by absolute path and finish with a reply only (no report file); the coordinator saves
  the reply to `reports/<name>.md`. The coordinator runs `git -C <user's checkout> status --porcelain` before the
  dispatch and after the reply and compares them, ignoring `.claude/worktrees/`. Any other difference (the user may
  edit their own checkout mid-run) is logged verbatim, named in the final report, and a Hard decision; not an
  automatic stop.
  Workers that run checks get a worktree (7.5).
- The coordinator takes the branch from the worker's report, not from the notification (which names the original
  `worktree-agent-<id>` branch, C2).

### 7.4 Ask and finish blocks: section 9.

### 7.5 Reviews and outside agent

Reviewers (outside or fallback) work detached at the exact reviewed SHA, make no start commit and write no file in the
repo; their report is their final reply (fallback) or their `-o` file (outside), which the coordinator saves into
`reports/` the moment the worker exits. Validation checks that every green result names the reviewed SHA.

Outside agent: the `codex` CLI. For layer 0 (the plan-ask challenger, 9.7), layer 3 (reviewer) and layer 4 (lenses) the coordinator
creates a detached review worktree at the reviewed head under `~/.orchestrator-claude/worktrees/<repo-slug>/<name>` and
runs, as a background Bash command, `codex exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-claude/last.md
-m <id> -c model_reasoning_effort=<lvl> "Your brief is <path>. Read it and follow it exactly."` (`-m` always an explicit
permitted id, 9.5). `-s workspace-write` with `-C <wt>` confines the reviewer's writes to the review worktree (tool caches from its checks land there). The
event stream (`thread.started`, the `thread_id`) is that background command's stdout; `last.md` holds only the final
message. The exit notification wakes the coordinator, which saves `last.md` into `reports/`.

Outside CLI missing (`codex --version` fails), refused, or failing after one restart: a fresh same-vendor reviewer runs
the layer: an Agent with `isolation: "worktree"`, a different and higher tier when the roster has one, whose Start block
is the identity check and `git switch --detach <head_sha>` (no start commit). Its worktree is cleaned up after it
finishes (clean, no commits: C5); that is fine, because its report is its reply, already saved, and its checks name the
SHA. The coordinator validates that reply without the worktree: its head SHA and every green must name the `sha`
recorded in `reviews`, which settles the head and porcelain checks (9.3); a gone worktree is never a reason for a
fresh reviewer. Logged and reported as `reduced coverage: same-vendor review (<reason>)`, never as a cross-model pass.

### 7.6 Waiting, launch check, stall, stop

- After dispatch the coordinator writes `state.json` (with each agent id, and each outside review's background task id)
  and ends its turn; notifications wake it. Never sleep or poll in a loop.
- A consult that returns asynchronously (the advisor-fallback worker's reply arrives in a later turn): the pending Hard
  decision is recorded in `reviews` (`of`: the decision) and in the log, and decided in the turn its reply arrives.
- Launch check: the Agent result carries an agent id and no error. An outside review: after other writes, read the
  background command's output once for the `thread.started` line and store the `thread_id`. Missing or errored: restart
  once on the same tier, never while the first launch's state is unknown (check the task is gone first).
- Stall: as orca; before calling it, check the worktree (`git -C <wt> log -1`, report, `ask.md`). Stop a live stalled
  agent with `TaskStop`, confirm it stopped, then retry from its last commit in a new worktree.

### 7.7 Names

- Run dir `~/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` (no legacy scan).
- Roster `~/.orchestrator-claude/roster.json` (the user's, read-only to the coordinator) and its run copy `<run dir>/roster.json`.
- Coordinator-created (review) worktrees `~/.orchestrator-claude/worktrees/<repo-slug>/<name>`; never under `%TEMP%`.
- Worker files `.orchestrator-claude/report.md` and `.orchestrator-claude/ask.md` in the worker's worktree
  (info/exclude); outside reviews also `last.md`. These are working copies; the durable copies are in the run dir (9.4).

## 8. Design: orchestrator-codex

### 8.1 Files

Same seven files under `skills/orchestrator-codex/`; frontmatter `name: orchestrator-codex`, the description pattern of 7.1.

### 8.2 Coordinator model

As 7.2, with: **no advisor** (user-directed amendment, coordinator msg_6ad348e5212a, 2026-11-30). orchestrator-codex
has no `advisor` tool, no advisor-fallback child and no `## Advisor-fallback brief`; no Codex worker ever runs on the Codex
frontier tier (9.5; the frontier tier serves only the plan challenge, which runs on the outside agent,
`claude`). Hard decisions (spec and plan approval, the final review's Critical findings, changing an approved spec
or frozen contract, scope cuts, stalls, a research recommendation) are decided by the coordinator alone from the
evidence (challenger and reviewer reports, diffs, the clarified brief) and logged with
`advisor: none (orchestrator-codex has no advisor)`. The Hard class stays (logged, with reasons and what was
weighed); only the consult is gone. The skill never instructs an advisor or advisor-fallback dispatch.
"Orca guide overrides" becomes "You answer every worker `ASK` yourself; every writing worker runs as its own `codex exec`
session in a worktree you create at its base."

### 8.3 Start preflight

1. Tools: `spawn_agent`, `wait_agent`, `followup_task`, `interrupt_agent`, `list_agents` (map by description if the
   names differ, X4; log the names used), and `exec_command` with `sandbox_permissions`. Missing: stop and tell the user.
2. Shell: `<codex>` in every command of the skill is `codex.cmd` on Windows (W2) and `codex` elsewhere; it is defined once and used everywhere.
3. Paths: from the home directory (`$HOME`, `$env:USERPROFILE`), long form (W1).
4. Run-root write test (X15): write the run dir's `state.json` under `~/.orchestrator-codex/runs/` with the default
   sandbox. Denied: stop and tell the user to restart Codex from the repo with `--add-dir <absolute runs dir>`
   (`~/.orchestrator-codex/runs`, not the whole `~/.orchestrator-codex`, so worker worktrees under
   `~/.orchestrator-codex/worktrees/` stay outside the coordinator's writable roots); persisting it in config (`sandbox_workspace_write.writable_roots`) is the user's own
   choice (global config, Gate class). Never write run records through escalated commands, and never under temp.
5. Real launch check (after the roster is built, 9.5, so the launch passes the standard tier's `-m` and `-c`): create the run's first worktree (escalated `git worktree add --detach <wt> <base_sha>` under
   `~/.orchestrator-codex/worktrees/<repo-slug>/<run>-preflight-<n>`, where `<n>` is the next unused preflight number in
   this run, 1, 2, ..., never the workstream `attempt`, so a resumed run's repeated preflight never collides with a
   retained earlier one, which stays in place and is reported; wave-2 task 2), then create `<wt>/.orchestrator-codex` with its own
   escalated one-line `mkdir <absolute wt path>/.orchestrator-codex` (valid in PowerShell and bash: forward slashes, no
   `-p`, no `&&`; final-review I2: whether `-o` creates parent directories is unverified, and the coordinator's sandbox
   cannot write under `<wt>`; the same step follows every `git worktree add` in the run), then run an escalated no-op `<codex> exec -C <wt>
   -s workspace-write --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "Read <run dir>/briefs/preflight.md and reply with its
   one word."`, where the coordinator first wrote a random word into `briefs/preflight.md` (the location every brief
   uses). Pass = `thread.started`, and the word read back by the coordinator itself from `last.md` (X18 path, or read by
   path). Then remove that worktree (plain remove; refused: kept and reported). Refused or failing: stop and tell the user why the skill needs it; never fall
   back to writers in the shared workspace.
6. Escalation (condition 4 and wave-1 finding 2): every escalated command (worktree creation, its `mkdir`, launch, resume,
   outside review, check-runner) is a one-shot approval requested with a `justification` naming the worker and path
   (stated per writer at dispatch: worktree add, `mkdir`, launch). Wave-2 task 2 (G4 at the point of use): the shared
   rule gives the form `justification: "<worker>: <action> <path>"`, one per command, never shared, and every escalated
   recipe (preflight worktree add, `mkdir`, launch, remove; writer worktree add, `mkdir`, launch; resume; outside review;
   check-runner) shows its own justification slot. The skill never offers a `prefix_rule`: a reusable
   prefix would match any target or policy. The launched command always fixes `-s workspace-write`; outside reviews
   get read tools only (8.7). Never `--dangerously-bypass-approvals-and-sandbox`, `danger-full-access`,
   `--approve-for-me` or `--dangerously-skip-permissions`. Persisting any rule is the user's own choice (global config,
   Gate class); the skill never proposes one.
7. Exclude: before the preflight launch the coordinator adds `.orchestrator-codex/` to `<git common dir>/info/exclude`
   with its file tool, so plain `git worktree remove` is not blocked by run files (W4). Denied: log it and expect
   every plain remove to be refused (the worktrees are then kept and reported). Whether the Codex coordinator's file
   tool may write that file is unverified (section 11).

### 8.4 Workers

- Writers (lead, integrator) and every worker that runs checks: the coordinator creates the worktree at the exact base
  (`git worktree add -b <run>-<workstream> <wt> <base_sha>`; same-vendor reviewers `--detach <wt> <head_sha>`), creates
  `<wt>/.orchestrator-codex` with the escalated one-line `mkdir` of 8.3 item 5 before any launch writes `-o` there, and
  launches `<codex> exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/last.md -m <id> -c
  model_reasoning_effort=<lvl> "Your brief is <path>. Read it and follow it exactly."` escalated, `yield_time_ms` 30000.
  `-s workspace-write` is fixed on every new session (resume takes no `-s`). Never `--ephemeral` (resume needs the session
  file).
- Handles: the launch call's own returned output (its yield) carries the first JSON line, `thread.started` with the
  `thread_id`; if the launch returned before printing it, the first poll does. The coordinator records each launch (worker,
  worktree, command, exec session id) in `state.json` before the first poll and adds the `thread_id` when
  `thread.started` appears. It never relaunches while the first launch's state is
  unknown (session still open, or no `thread_id` seen and the session not confirmed exited).
- A headless lead is a top-level Codex session: SDD's `spawn_agent` children inherit its worktree cwd and sandbox (X3).
- Replies and follow-ups: write the text to `<run_dir>/briefs/<name>-reply-<n>.md`, then escalated `<codex> exec
  resume <thread_id> --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "Read <reply path>
  and follow it."` (no `-s`; `-m` and `-c` are accepted per `codex exec resume --help`, not run), only after the
  previous exec session for that thread has exited; cwd is kept (X11), but the reply still opens with the re-entry line.
  Spawned workers get no re-entry line (`followup_task`).
- Read-only workers that run no checks: `spawn_agent` (`fork_turns: "none"`, `model`, `reasoning_effort`), message =
  the brief path line; replies via `followup_task`. `task_name` is normalized to lowercase letters, digits and
  underscores (X2), made unique per run (`<run>_<role>_<n>`, the run slug normalized the same way), and the handle the
  spawn returns is written to `state.json`. Finish is a reply only; the coordinator saves it to `reports/<name>.md`.
  A spawned child runs in the coordinator's workspace, the user's checkout (X3), so the 7.3 rule applies to every
  spawned worker (specialist, research): `git status --porcelain` of the user's checkout before the
  spawn and after the reply, compared ignoring run-created paths; any other difference is logged verbatim, reported,
  and a Hard decision, not an automatic stop.
- The brief's Start block has no base switch (the coordinator set the base); it checks the toplevel is the worktree it
  was given, merge-base and `pwd`, and fails closed with an ASK as in 7.3.
- The Codex writer path (escalated launch from an interactive coordinator) is unverified until an interactive Codex
  run exists; README, scenarios and the final report say so. Every run ends with the step 8 report, a blocked or
  early-stopped one included, and every report carries two standing lines: the writer path is unverified live; one
  approval prompt per escalated command is an accepted risk. A separate sentence follows (ruled, wave-1 #2 managed hooks):
  every report also states that managed hooks still run in the outside reviewer (accepted risk). SKILL.md step 4
  records each launch (worker, worktree, command, exec session id) in `state.json` before the first poll, at the point of use.
- ASK routing (SKILL.md step 5): headless writers are answered via `<codex> exec resume`, spawned helpers via
  `followup_task`.

### 8.5 Waiting

Codex has no wake, so the coordinator stays in its turn while workers run. After each launch it polls every running
exec session with an empty `write_stdin` (`yield_time_ms` up to 300000) and waits on spawned children with
`wait_agent` (up to 3600000), doing its log and state writes between polls. On exit it reads the `-o` file and saves it
(9.4). No wrapper scripts and no shell `sleep` loops. A headless worker dies with the coordinator session that launched
it (X14), so the coordinator does not end its session while one runs; if it ends anyway (crash, interrupt), 9.4 applies.

Asking the user while headless workers run (gate items, and ASKs the coordinator must escalate): if
`request_user_input_async` is in the tool list (X17), ask with it and keep polling; the answer arrives as a new user
message, which the coordinator logs and acts on at its next step. Without that tool, or if no answer arrives while
workers still run, apply the conservative rule: park the item (in `pending_gates`), tell the worker that raised it to
park it, let every running headless worker settle (ASK, DONE or exit), write `state.json`, then end the turn with the
question; resume workers with `codex exec resume` after the answer. Whether an escalated exec session survives the end
of an interactive coordinator turn is not probed (section 11), so the rule never ends a turn while one runs.

### 8.6 Launch check, stall, stop

- Launch check: `thread.started` in the launch output or the first poll; else confirm the session exited, then restart
  once.
- Stop a headless worker: launch it with `tty: true` and send Ctrl-C (`\u0003`) through `write_stdin`, then confirm the
  session exited (unverified, section 11). Spawned children: `interrupt_agent`.

### 8.7 Outside agent

`claude -p --safe-mode --model <roster value> --effort <lvl> --tools "Read,Grep,Glob" --strict-mcp-config
--disable-slash-commands --permission-mode dontAsk --allowedTools Read Grep Glob --output-format json "Your brief is
<path>. Read it and follow it exactly."` with `workdir` = the review worktree, escalated (X13: escalated form not run).
Read tools only, enforced by the available tool set, not by permissions alone (C12): no Bash, Edit, Write, MCP,
plugin or skill tools, because an escalated process could otherwise write into the user's checkout by absolute path.
`--safe-mode` keeps the escalated process from running hooks it would otherwise load: probed (C13), project hooks are
skipped and the tool set is unchanged; per `claude --help` (not probed), user hooks and plugins are skipped too.
Residual: managed policy settings and managed-plugin hooks still apply: an accepted risk owned by the machine's
administrator (section 11), disclosed three ways (ruled, wave-1 #2): the escalated launch's `justification` says managed
hooks still run; the Codex final report carries it as a standing line (8.4); the skill lists `--safe-mode` skipping user
hooks and plugins as unverified live (not probed). `--bare` is not used (C13: it breaks OAuth login).
The coordinator checks the JSON result before accepting it: if the reviewer reports or uses any tool outside Read,
Grep, Glob (and the read-only advisor), or the restriction flags are rejected by the installed CLI, the layer is
`reduced coverage: same-vendor review (outside reviewer tools not restricted)`, never a cross-model pass. The reviewer reviews by reading. The brief's `Verify with:`
commands run in a check-runner (8.8) in the review worktree at the reviewed SHA, logged as run by that check-runner; the check-runner finishes before the reviewer that reads its files is launched. The reviewer cannot run `git diff`, so for layer 3 and 4 reviews the coordinator reads `git diff <base>..<head>` (fix wave 2: `<old>..<new>`; integration review: the integration range) from its own checkout without approval (8.8), saves it with its file tool to `reports/<name>.diff`, and names that file in the brief's `{{inputs}}` (final-review I1). The reviewer's report is the JSON result's text, which the coordinator saves
into `reports/`. Missing, refused or failing after one restart: a same-vendor fallback reviewer (headless `codex exec`
in a detached review worktree, a different and higher tier when the roster has one), logged and reported
`reduced coverage: same-vendor review (<reason>)`.

### 8.8 Check-runner (the Codex coordinator's hands outside its workspace)

Plain `git -C <wt>` fails in the coordinator's sandbox (X16), but the `safe.directory` form works without approval
(X18). Head, log, diff and porcelain checks in a worker or review worktree therefore run directly as
`git -c safe.directory=<wt> -C <wt> --no-optional-locks <command>`, logged coordinator-run; porcelain lines that are
only global-ignore noise (X18) are named as such in the log, never silently dropped. Branch heads and diffs can also
be read from the coordinator's own checkout (`git rev-parse <branch>`, `git diff <base>..<branch>`).

Tests are different: a no-layer-3 re-run of `Verify with:` and the outside reviewer's checks run in a check-runner, an
escalated one-shot `<codex> exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/check-<n>.md` (the
X7/X8 path, standard tier; its model and tier resolved first, then that tier's effort per 9.5, wave-2 task 2). Its brief is a fixed list of commands; for each it redirects the command's raw stdout and stderr to
`.orchestrator-codex/check-<n>-<k>.out` and writes the exit code to `.orchestrator-codex/check-<n>-<k>.exit` in that
worktree, and does nothing else. `<n>` is new per run, so every command gets fresh files. Before the launch the coordinator records that worktree's
`rev-parse HEAD` (equal to the SHA under check) and `status --porcelain --untracked-files=no` (empty); a dirty or moved
tree rejects the run; after the exit it re-reads both, and a changed HEAD or tracked file voids the run. The coordinator reads those files itself (the check-runner's
transcript is not the evidence); an incomplete `.out`/`.exit` pair (either missing) or a missing or non-zero `.exit`
fails that command. It copies them into `reports/<name>-check<n>/`, and logs the counts as run by the check-runner, never as
coordinator-run.

### 8.9 Names

As 7.7 with `orchestrator-codex` and `.orchestrator-codex/`; worker files `report.md`, `ask.md`, `last.md`.

## 9. Shared contracts (both skills, each carries its own copy)

### 9.1 ASK block

An ASK ends the worker's turn (condition 6). Before it, the worker finishes and commits all unblocked work, and writes
long context to `.orchestrator-<vendor>/ask.md`; a reply-only worker (no worktree) keeps the context in the ASK and
writes no file (its `Worktree`, `Branch` and `Head` are `none`). Spec and plan approvals and gate items stop at once (nothing past
that document or action continues). The final message starts exactly:

```text
ASK
Question: <one paragraph>
Recommendation: <yours>
Context file: <absolute path or none>
Parked: <items parked until the reply, or none>
Worktree: <absolute path> Branch: <branch> Head: <full SHA>
Attempt: {{attempt}} (or a later message's)
```

`{{attempt}}` is the workstream's current `attempt`, refilled in every new brief (a retry or Restart brief too; other workers: 1); a later message's number replaces it. The coordinator's reply names a reply id (`reply-<n>`, the reply file's name); the worker writes "approved" only next
to that id.

### 9.2 DONE block and report

The report file holds orca's Finish fields in order, with `Worktree` after `Branch` and `Attempt` (as in the ASK block) first: Attempt; Status; Branch; Worktree; head
SHA; Base; Verification; Unverified; Failed or skipped; Also changed; Decisions; Result; Open risks. The final message
starts with `DONE <status>` and repeats the report. Status as before (done, done_with_concerns, blocked, failed).

### 9.3 Validation and stopped without reporting

Orca's `## Validating a report`, with the report path `.orchestrator-<vendor>/report.md`, porcelain listing only
`.orchestrator-<vendor>/`, and these per-skill mechanics:
- Claude: head check `git -C <worktree> rev-parse HEAD` and porcelain run by the coordinator; no layer 3: the
  coordinator re-runs `Verify with:` in the worker's worktree, logged coordinator-run. A fallback reviewer whose
  worktree is gone is validated against the `sha` in `reviews` (7.5).
- Codex: head and porcelain checks with the X18 `safe.directory` form (or `git rev-parse <branch>` from its own
  checkout), logged coordinator-run; any `Verify with:` re-run through a check-runner, accepted only per 8.8 (HEAD and
  tracked files unchanged around the run, every `.out` and `.exit` read by the coordinator), logged as run by it.
- Reply-only workers (specialist, research, advisor fallback): the checks that need a worktree (head, porcelain) are
  skipped; Base, Branch and Worktree are `none`.
- Send back (writers): SendMessage or `codex exec resume` with a fix-up file. An incomplete reviewer, challenger or lens
  report is never sent back (its worktree may be gone): a fresh reviewer runs that review.

Reviewers, challengers and lenses (both skills) run detached at the exact reviewed SHA with no start commit; their
report is their final reply or `-o` file, saved into `reports/` as soon as they exit; their head SHA is the reviewed
SHA and every green result must name it. Specialists, research and (Claude) advisor-fallback workers finish with a reply only (no report
file, `Base: none`); the saved reply is validated for the Finish fields that apply (Status, Result, Unverified).

A worker turn that ends with neither an `ASK` block nor a complete report is "stopped without reporting": read the
worktree state (Claude: `git -C <wt> log` and status; Codex: `git log <branch>` from its own checkout or the X18
`safe.directory` form), read the report and ask files by path, send one follow-up (re-entry line, what is missing); if that also
ends without either, apply the stall triggers. If the worktree is gone, there is no follow-up: a fresh worker with its
Restart brief. A reply-only worker has no worktree to read: one follow-up asking for the DONE block, then a fresh worker.

### 9.4 Worker lifetime, resume and state

Lifetime rules (condition 3):
- Write each worker's handle (Claude agent id; Codex `thread_id` or task name), mechanism, worktree and branch into
  `state.json` before ending the turn (Claude). Codex records each launch (worker, worktree, command, exec session id)
  before the first poll and adds the `thread_id` when `thread.started` appears (8.4).
- Durable state lives in the run dir, not in ignored worktree files: at every handoff (each ASK, each report, each
  reviewer exit) the coordinator copies the ASK text and its context file to `briefs/<name>-ask<n>.md`, every report to
  `reports/<name>.md`, and the branch and head SHA to `state.json`. Handles are conveniences.
- Missing worktree (swept, deleted, or a crash): its Restart brief goes to a fresh worker, reconstructed from the branch
  and the run dir copies, never from memory, and never as a follow-up to the old session: a new worktree at
  the branch head (Claude: a fresh Agent with `isolation: "worktree"` whose Start block switches to `<branch head SHA>`
  on a new `-retry<n>` branch; Codex: `git worktree add -b <branch>-retry<n> <wt> <branch head SHA>`), plus a Restart
  block built from the run dir copies.
- Claude: agent ids work for SendMessage within the coordinator session (C6); assume none survive into a new session.
- Codex: a `thread_id` is resumable with `codex exec resume` from any later session (session files persist; never
  `--ephemeral`); exec session ids and spawned children do not survive the coordinator's session. A headless worker
  dies with the coordinator session that launched it (X14): the coordinator never ends its session while one runs.
- Same-worktree resume only after confirmed exit: the coordinator resumes a thread in its worktree (`codex exec resume`,
  or SendMessage on Claude) only when the old process is confirmed gone (the exec session reported exit, in this
  session or recorded in `state.json` by an earlier one (Codex), `TaskStop` succeeded, the notification arrived, or,
  in a new session, `state.json` records the worker `asking` or `done` with its ASK or report copied into the run dir). After a crash with no such confirmation, liveness is unverifiable. An
  untrusted handle (an ended session's, or exit unconfirmed) is never messaged, stopped, interrupted, resumed or
  polled: it is reconciled passively, from files and git. `TaskStop` and `interrupt_agent` apply only to a handle from
  the coordinator's own session.
- Lost worker (amendment, coordinator msg_ae816ad5e573): a worker whose session ended without an ASK block or DONE
  report and whose exit is confirmed is resumed in place first, in its own worktree with its context (Claude:
  `SendMessage` to its agent id while valid in this session; Codex: escalated one-shot `<codex> exec resume
  <thread_id>` with a reply file), opening with the re-entry line and the Restart facts (branch, last commit full SHA,
  settled, remaining, uncommitted changes are the worker's own unreviewed draft); Codex records the new handle in
  `state.json` and runs the launch check. Only when that resume is impossible (Claude: agent id from an earlier coordinator
  session; Codex: thread not resumable or worktree missing) does the Restart path run in a new `-retry<n>` worktree.
  Tier-up and stall retries stay new worktrees. A pause is a message, not a process freeze: a lost paused worker is
  resumed in place once the user lifts the pause, and the resume message states whether the pause still holds.
- Attempt numbers (review wave 2): each workstream's `attempt` in `state.json` is 1 at launch and +1 per relaunch or
  message opening a worker turn (reply, send-back, follow-up, resume); that message names `Attempt: <n>`, and the ASK
  and DONE blocks copy it. An ASK or DONE whose `Attempt` is not the current `attempt` is stale: logged, never accepted.
- Pause persistence: a user pause is recorded per workstream as `pause` (`by`, `at`, `ref`: the user's message, quoted,
  or its `decisions.md` entry time), written to `state.json` when set or lifted. Resume checks it before any reopen or restart: a paused worker stays idle (no
  message, restart or new worker) until the user lifts it, and the user is told. A saved ASK (`asking`, ASK copied to
  the run dir) is answered through the normal reply flow, never as a lost worker (Claude in a new session: Restart in
  a new worktree with the ASK, its answer and the Restart facts; Codex: escalated `exec resume` with a reply file).
- A worktree whose liveness is unverifiable is read with no status, or only with `--no-optional-locks` (Claude:
  `git -C <worktree> --no-optional-locks status --porcelain`; Codex: the `safe.directory` form), so git does not
  refresh or write its index.
- Liveness unverifiable (no notification or exec session to read, exit not confirmed): leave that worktree untouched,
  never start or resume a second agent in it, log and report it. Recovery is the Restart procedure in a NEW worktree
  from the branch's last commit (Hard decision, logged), never in the old one.
- Gate answers: the answer is logged and the item cleared from `pending_gates`; a mid-run answer keeps `phase`. `phase`
  becomes `done` only after the final report, with nothing pending. The coordinator runs an approved command only for
  run work; user-owned actions go to the user as exact commands (section 3).
- Cleanup, only after the terminal review closed and every worker's exit is confirmed: archive each worktree's
  declared artifacts (report, `last.md`) into `reports/`, then plain `git worktree remove <wt>` (never `--force`;
  Codex: escalated) for each lead and integrator worktree, and any review worktree left, that this run created;
  branches stay. `.orchestrator-<vendor>/` is in `<git common dir>/info/exclude` (Claude: added at the run start, writers
  also at Finish; Codex: 8.3 item 7), so ignored run files do not block the remove (W4). A refused (dirty) worktree is
  kept, logged, and listed in the final report with its contents and its remove command (cache-only leftovers listed
  separately). Review worktrees are cleaned the same way when their review closes.
- Run dir: a directory that already exists gets `-2`, `-3`, ... appended; a run dir is never reused.

`state.json`:

```json
{"repo": "", "common_dir": "", "task": "", "user_language": "", "phase": "recon|clarify|dispatch|review|integrate|gate|done",
 "size": "trivial|small|standard|large|research", "base_sha": "",
 "workstreams": [{"name": "", "mechanism": "", "handle": "", "agent": "", "model": "", "effort": "",
   "branch": "", "worktree": "", "base_ref": "", "deps": [], "head_sha": "",
   "status": "pending|running|asking|done|failed|parked", "review_waves": 0, "attempt": 1, "pause": null}],
 "reviews": [{"name": "", "mechanism": "", "handle": "", "of": "", "worktree": "",
   "status": "running|done|unavailable|reduced", "sha": "", "workstream": "", "fixed_by": ""}],
 "pending_gates": [{"item": "", "asked_at": ""}], "updated_at": ""}
```

`repo` is `git rev-parse --show-toplevel` and `common_dir` the absolute `git rev-parse --git-common-dir`; `reviews[].sha`
is the SHA under review (the reply of a reviewer whose worktree is gone is validated against it).
`mechanism`: `agent` or `bash-codex` (Claude); `codex-exec`, `spawn` or `claude-p` (Codex). Resume (`resume`, a new
session, or after compaction):
1. Find runs with `phase != "done"` under the skill's run root, keeping only runs whose `repo` and `common_dir` equal
   this checkout's (canonical, absolute).
2. Read `state.json`, the run copy of the roster and each worktree passively (`git log -1`, report, ask file). Codex: a
   resumed session is a new Codex session, so before any launch it re-runs preflight items 1, 2, 4 (writing this run's
   `state.json`, not creating a run dir) and 5 (8.3).
3. Reconcile liveness first, for every unsettled workstream, review (and Codex check-runner); settled entries are not
   re-validated: a `done` workstream whose worktree cleanup removed is checked only by `git rev-parse <branch>` equal
   to `head_sha`, and a closed review needs nothing. Exit confirmed (above): a report
   counts only if it is that attempt's (its `Attempt`, branch and worktree match `state.json`) and its head SHA equals `git
   rev-parse <branch>` (reviews: their `sha`), even when `head_sha` is set; validate it. No report: a workstream is
   resumed in place with the re-entry line and the Restart facts (Claude: `SendMessage`, only for an agent id of this session; Codex: `codex exec resume
   <thread_id>`), else restarted in a new worktree; a review, check-runner or spawned worker gets a fresh one (an open
   advisor-fallback entry: a fresh consult, then decide). Exit unconfirmed: liveness unverifiable; never accept its
   report. Worktree gone: its Restart brief in a fresh worker.
4. Re-ask unanswered `pending_gates` items, continue from `phase`, never re-dispatch settled work.

### 9.5 Model routing

Tiers, roles, effort policy (`medium` and `high` only; frontier always `medium`), escalation and the vendor rule as in
orca. One roster per skill, same schema; agents `claude` and `codex`. The user's `~/.orchestrator-<vendor>/roster.json`
is read-only to the coordinator in both skills (one contract; on Codex it is outside the writable `runs` dir): the
coordinator copies it into `<run dir>/roster.json`, adds tiers discovered from a vendor cache and any rejections there,
and reads that run copy first on resume. Fill rule: user entries win; Codex tiers from `~/.codex/models_cache.json`
(orca's rule); Claude has no checkable cache, so without user entries its tiers stay empty. A missing or empty user
roster is not an error: the run copy starts empty and the empty-tier rule below applies. The run copy may carry
`"excluded": ["<value>"]` (a model value the run must not use, such as the Codex `frontier` value below); an excluded
value stays excluded in every tier that lists it.
Condition 5: on the Agent path a tier value must be one the session's own Agent schema lists for `model` (today an
enum of aliases, C3); other values are passed only to `claude -p --model`. A value the Agent tool rejects is dropped
for the Agent path only: the coordinator records the rejection (run-copy `roster.json` field `rejected`, per mechanism), keeps
the user's entry (it may be valid for `claude -p`), logs it, and restarts the worker with the `model` parameter omitted
(the agent default; `inherit` is passed only if the live schema lists it). This amends condition 5 (wave-1 finding 10).
Empty tiers put every non-Codex role on the agent default (Agent: `model` omitted; `claude -p`: `--model` omitted).
Explicit Codex model (coordinator ruling, Hard, approved; wave-2 task 2, replacing the earlier effective-default rule):
every Codex launch (headless `codex exec`, `exec resume`, `spawn_agent`, preflight, check-runner, and orchestrator-claude's
outside `codex exec`) passes an explicit permitted model id from the run copy (its tier's value, else the nearest
permitted tier's; never `excluded`); no Codex launch omits `-m`/`model`, and `~/.codex/config.toml` is never relied on.
A rejected value relaunches with the next permitted id. With no permitted id (including no Codex tier at all: no roster
entry and no usable `models_cache.json`) the role is `reduced coverage: same-vendor review (no permitted codex model)`
(claude's outside review) or fails as a Hard decision decided alone (orchestrator-codex, the routing-failure stop); the coordinator logs `model: inherit (no roster tiers)` once per run and the README says so. The skills write no ids, no alias-to-tier mapping and no model family.
orchestrator-codex, Codex frontier tier (user-directed amendment, coordinator msg_0d6f9b33f7a0, 2026-11-30): the
coordinator never starts a Codex worker (headless `codex exec` or `spawn_agent`) on the Codex `frontier` tier, whatever
the roster holds; the run copy lists that value under `excluded` and the coordinator logs `codex frontier tier: not used
(orchestrator-codex)` once per run. The highest Codex tier is `smart`: a Codex worker on `smart` gets no tier-up after
a capability failure; it goes straight to the Hard-decision path (decided alone, 8.2), with no effort step (the
effort amendment below). "A missing tier takes the nearest higher one" never resolves to the Codex frontier tier. The outside
agent (`claude -p`) is unaffected: the plan challenge still runs on Claude's frontier tier. The skill's routing text
carries the rule as "never on the Codex frontier tier".
orchestrator-claude, Codex frontier tier (user-directed amendment, coordinator msg_5f209c0ea430, 2026-11-30): the
same ban, so no worker of either skill runs on the Codex frontier tier. The outside agent (`codex exec`) never runs
on the Codex `frontier` tier; the plan challenge (at the plan ask, spec and plan together) runs on the Codex `smart`
tier at effort `high` (a review role). The run copy lists the Codex `frontier` value under `excluded` and the coordinator logs
`codex frontier tier: not used` once per run; "nearest higher tier" never resolves to it. Claude's own tiers are
unchanged (Claude frontier may still serve Claude-side roles, such as the same-vendor fallback reviewer's higher
tier). Shared wording in both skills' routing text: "never on the Codex frontier tier".
orchestrator-codex, Codex worker effort (user-directed amendment, coordinator msg_48aa6988af9a, 2026-11-30): every
Codex worker (headless `codex exec` leads, integrators, same-vendor fallback reviewers, check-runners; `spawn_agent`
specialists and research) runs `model_reasoning_effort=medium` / `reasoning_effort: medium`, except workers on the
Codex `cheap` tier, which run `high`; no other Codex effort level in any role or wave. This replaces, for Codex
workers in this skill, orca's "smart and standard: `high` for reviews" (a Codex same-vendor fallback reviewer or lens
runs `medium`). Escalation for Codex workers: no effort step for smart or standard workers; a standard-tier worker
may tier up to smart (at `medium`); a capability failure on a smart Codex worker goes straight to the coordinator's
Hard decision (alone, no advisor), then `failed` per the escalation rule. One effort rule covers every launch and
resume by the worker's effective tier (the preflight launch, check-runners and `codex exec resume` included: `-m` and
`-c model_reasoning_effort` are passed on resume too). A rejected or unlisted `medium` falls back to the agent default
effort (flag omitted), logged; a rejected cheap-tier `high` is a routing failure: a different permitted tier at
`medium`, else a Hard decision decided alone. The outside agent (`claude -p`) keeps orca's effort table (plan challenge
on Claude frontier at `medium`; outside reviews and the security lens at `high`, the other lenses at `medium`; a rejected
`high` falls back to `medium`, and `medium` to its default). The skill's routing text states
"Codex workers: `medium`; Codex cheap tier: `high`". The previous paragraph's escalation is worded to match (no effort
step for orchestrator-codex). orchestrator-claude is unaffected.

### 9.6 DAG

Preconditions as orca. The coordinator writes `deps` into `state.json` and `contract-base.txt` with the frozen contract
head; on each wake (Claude) or poll round (Codex) it starts every ready workstream, at most about 4 running.
Chained overlap: a later link may start from workstream N's validated head before N's layer 3 ends. Layer-3 findings on
N then go to the newest started link of the chain (N+1, or N+2 if it already branched from N+1) as a named wave,
recorded in `reviews` (`workstream` N, `fixed_by` the link). Before the gate the coordinator checks each accepted fix
is on the result tip (`git merge-base --is-ancestor <fix commit> <result head>`, logged); a missing one goes to the
last lead as a wave.

### 9.7 Layer 0 and advisor caps (orca update ported)

Both skills port orca's `b768ba9` / `3092f9b` cadence, with each skill's own challenger mechanism (Claude: `codex exec`
in a detached review worktree; Codex: restricted `claude -p` plus a check-runner):

- Spec ask: the coordinator checks the spec itself against the clarified brief and non-goals; no challenger.
- Plan ask: the one cross-review, one read-only outside-vendor challenger on spec AND plan together; its scope adds
  spec-plan mismatches; spec fixes it requests belong to that ask, not to a later spec change. Model-routing row
  "Plan challenge (at the plan ask, spec and plan together)". SKILL.md step 5: "plan approval runs layer 0".
- Re-check after "fix first": the coordinator decides alone from `git diff <old>..<new>` per finding (`finding ->
  verdict`), with no advisor and no new challenger, even after a redesign; at most 2 fix rounds per ask, then the
  coordinator rules (fix, or approve with logged accepted risks).
- `## Advisor caps` (coordinator-checks.md): the advisor is optional at three points, at most once each, only when the
  coordinator judges a second view worth it: the spec ask; the plan ask, after its challenger reports; the final review
  (layer 3 with its fix waves and lenses), and only for a Critical finding. Re-asks after "fix first" and fix waves get
  no consult. These caps override the Hard rule's same-turn consult for those decisions; skipped consults are logged
  `advisor: n/a` ("where `## Advisor caps` lets you skip it", run-records.md). Other Hard decisions (a later change to
  an approved spec or frozen contract, scope cuts, stalls) keep their consult. SKILL.md: "Spec ask, plan ask, final
  review: advisor optional, at most once each".
- Lead brief: "then the plan before SDD"; "If Target names steps to skip or a different role (integrator), it overrides
  the skill list below." SKILL.md language and portability lines shortened as in orca; gate bullet "ask the user now".
- Cross-review therefore runs twice per standard run: the plan-ask challenger and layer 3 at the end.
- orchestrator-codex has no advisor (8.2): the challenger cadence, the re-check rule and `At most 2 fix rounds` apply
  as above, but its `## Advisor caps` is one sentence stating that the skill has no advisor and why; the cap wording
  (`at most once each`, `only for a Critical finding`, `override the Hard rule`), `advisor: n/a`, `lets you skip it`
  and the SKILL.md advisor line are orchestrator-claude only. Codex Hard decisions log
  `advisor: none (orchestrator-codex has no advisor)`.

### 9.8 Research and clarify

As orca. Repo-answerable questions go to read-only workers (Claude: an Explore or general-purpose Agent; Codex:
`spawn_agent`); docs facts to a web-search worker that returns URLs; judgement to `ask-chatgpt` (one driver).
Repo-bound judgment: Claude asks the advisor; Codex has none, so the coordinator decides alone from the read-only
workers' evidence, and the research recommendation is a Hard decision logged `advisor: none (...)`.

## 10. Tests and docs

- `tests/orchestrator-claude/check.sh`, `tests/orchestrator-codex/check.sh`: orca's checks adapted (exists, frontmatter,
  links, budget, english, no_heredoc, gate, routing, portable, contracts, research, review, records, skill_body,
  coordinator, audit_rules); `orca_live` replaced by `native` (platform required strings from sections 7-9); plus
  `zero_orca` (case-insensitive `orca` anywhere in the skill files; `orchestration skill`, `orchestration worker-`,
  `orchestration send`, `orchestration ask`, `worker-start`, `dispatch_id`, `dispatch:`, `task-create`, `run-create`,
  `--spec-file`), each pattern proven by planting it in a temp copy, `self_contained` (no path into another skill folder, no `../`), `safety`
  (no bypass flag named except inside a "never" sentence), and `readme` (both skills documented in all three READMEs).
- `tests/orchestrator-<vendor>/mutation.sh`: copies the skill and README set to a temp dir, plants each forbidden string
  and removes each new required string one at a time, asserts `check.sh` fails each time; output saved as
  `tests/orchestrator-<vendor>/results/mutation.txt`.
- `scenarios.md` per skill: trivial run; standard run with an ask and spec approval; resume after compaction;
  outside-vendor CLI missing; report missing evidence; gate item; early-ASK worktree (Claude) or escalation refused
  (Codex); worker stopped without reporting; large DAG.
- READMEs: a section per skill (what, setup, quick start, troubleshooting) and a "which orchestrator" table, in all
  three languages; README.md keeps the two effort sentences the orca check needs; the Codex section states that its
  writer path is unverified live and that orchestrator-codex has no advisor (it decides Hard calls alone), and both
  state the `model: inherit (no roster tiers)` behaviour.

## 11. Unverified and open risks

Accepted risks (coordinator spec-approval ruling, reply to msg_4aa994ea7478):
- Gate timing on Codex: without `request_user_input_async`, a gate question waits until running headless workers
  settle, unlike orca's "ask immediately". README and scenarios say so.
- Approval prompts on Codex: with no reusable rule, every worktree creation, its `mkdir`, escalated launch, resume,
  outside review and check-runner is one user approval (a standard run: roughly 10 to 20, plus one `mkdir` per worktree). The README states the count and the
  `--add-dir ~/.orchestrator-codex/runs` restart requirement.
- No advisor on Codex (user-directed, msg_6ad348e5212a): Hard decisions get no second view; the plan-ask challenger
  and layer 3 reviewers remain the independent checks.
- Writable roots: the lead narrowed `--add-dir` to `~/.orchestrator-codex/runs` (Taste), so worker worktrees are not
  writable by the coordinator or its spawned children; the runs dir itself (briefs, reports, state) is writable by them.

- Interactive Codex coordinator: each escalated launch, resume and review prompts the user once (no `prefix_rule`); not
  exercised (X8 covers exec mode only). The Codex writer path stays unverified until an interactive run.
- `claude -p` launched escalated from Codex (X13): not run. The tool restriction (C12) was probed from Claude Code's Bash
  with haiku, not from a Codex coordinator and not with a real review brief.
- Identity check and fail-closed Start block: designed from probes A-D; the failure path itself not run.
- Agent tool rejecting a roster value and the restart with `model` omitted: not run.
- Stopping a headless `codex exec` with Ctrl-C through `write_stdin` on a `tty: true` session: not run.
- Nested Claude subagents' cwd (C9): mitigated by the re-entry check in implementer prompts.
- Claude Code's sweep (C5) may remove a lead's worktree after `cleanupPeriodDays`; branches live in the common `.git`,
  so the result branch is expected to survive (not verified). The final report names branches, not only paths.
- Codex tool names drift across versions (X4); Start maps them by description.
- Async user answers (X17) arriving during a long polling turn: not probed; an escalated exec session surviving the end
  of an interactive coordinator turn: not probed (8.5 never relies on it).
- `codex exec -o` creating its parent directories: not probed. The skill creates `<wt>/.orchestrator-codex` with an
  escalated one-line `mkdir` after each `git worktree add` (8.3 item 5), which costs one more approval per worktree.
- Check-runner (8.8): built from the verified X7/X8 path, but a check-runner running a real test suite (network,
  caches) and its raw-output redirection not exercised.
- `--safe-mode` (C13): probed only from Claude Code's Bash with a project hook; not run from Codex, and escalated launch
  from Codex stays unrun (X13). User hooks, plugins and CLAUDE.md skipping rest on `claude --help`, not on a probe. Managed
  policy settings and managed-plugin hooks still run under `--safe-mode`: an accepted risk, owned by the machine's
  administrator, listed in the skill's accepted risks, named in the escalated launch's `justification`, and stated in
  every Codex final report; the skill lists user-hook and plugin skipping as unverified live.
- `codex exec resume` with `-m` and `-c` (8.4, 9.5): accepted per `codex exec resume --help` (0.172.0), not run.
- Codex coordinator writing `<git common dir>/info/exclude` with its file tool (8.3 item 7): unverified. If it is always
  denied, every plain `git worktree remove` is refused (W4), every worktree (the preflight one too) is kept and reported,
  and the skill states that consequence. An escalated alternative is the controller's call.
- Plain `git worktree remove` facts (W4) were probed on Windows with git 2.55.0.windows.5 only.
- X18 on macOS (no separate sandbox user there; `safe.directory` may be unnecessary): not probed.
- Run-root writability on macOS (Seatbelt sandbox) and whether temp is writable there: not probed.
- macOS: no probe ran there at all (paths, `codex` resolution, sandbox user, Claude worktree location).
