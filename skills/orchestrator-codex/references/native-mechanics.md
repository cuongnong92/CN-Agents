# Native mechanics

How the coordinator starts, follows up, stops and waits for workers with Codex's own tools. Verified on codex-cli 0.172.0 (Windows 11); macOS not probed.

Never pass --dangerously-skip-permissions, bypassPermissions, --dangerously-bypass-approvals-and-sandbox, danger-full-access or --approve-for-me.
Never offer a prefix_rule: a reusable prefix would match any target or policy.

## Start preflight

At step 1 (Start), in order, before any worker starts:

1. Tools: `spawn_agent`, `wait_agent`, `followup_task`, `interrupt_agent`, `list_agents`, and `exec_command` with `sandbox_permissions`. Names drift: map them by description; log the names used. Missing: stop and tell the user.
2. Shell: on Windows call `codex.cmd`.
3. Paths: build every path from the home directory (`$HOME`, `$env:USERPROFILE`) in its long path form; the sandbox denies writes under 8.3 short paths, which the OS temp dir yields. Never use temp.
4. Run-root write test: write the run dir's `state.json` under `~/.orchestrator-codex/runs` with the default sandbox. Denied: stop, write records nowhere else, and tell the user to restart Codex from the repo with `codex --add-dir <absolute path of ~/.orchestrator-codex/runs>` (only `runs`, never its parent; persisting it in config is the user's choice, Gate). Never write run records through escalated commands.
5. Real launch, challenge-response: write a random word into `<run dir>/briefs/preflight.md`; escalated `git worktree add --detach <wt> <base_sha>` at `~/.orchestrator-codex/worktrees/<repo-slug>/<run>-preflight`; escalated `codex.cmd exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/last.md "Read <run dir>/briefs/preflight.md and reply with its one word."`. Pass: `thread.started` in its output and the word, read by you from `last.md`, matches exactly. Remove the worktree. Refused or failing: stop and tell the user why the skill needs it; never fall back to writers in your workspace.

## Escalation

Every escalated command (worktree add or remove, launch, resume, outside review, check-runner) is one `exec_command` with `sandbox_permissions: "require_escalated"` and a `justification` naming the worker and path: a one-shot approval. No reusable approval rule; persisting one is the user's choice (Gate). Every launch fixes `-s workspace-write`; never `--ephemeral` (resume needs the session file).

## Workers

Prompt, always: "Your brief is `<absolute brief path>`. Read it and follow it exactly."

- Writers (lead, integrator) and every worker that runs checks: create the worktree at the exact base, then launch, each one escalated command (`yield_time_ms` 30000, `tty: true`):

```text
git -C <user's checkout> worktree add -b <run>-<workstream> <wt> <base_sha>
codex.cmd exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "Your brief is <absolute brief path>. Read it and follow it exactly."
```

  `<wt>` is `~/.orchestrator-codex/worktrees/<repo-slug>/<name>`, absolute. Same-vendor reviewers: `worktree add --detach <wt> <head_sha>`. Omit `-m` without a roster value. A headless lead's own `spawn_agent` children inherit its worktree. Never spawn a writer: a child runs in your cwd and sandbox, and git fails for it elsewhere (the Windows sandbox is a separate user).
- Handle: `thread.started` with the `thread_id`, the first JSON line, in the launch's returned output or the first poll. Write the `thread_id` and exec session id to `state.json` before any wait. Never relaunch while the first launch's state is unknown.
- Read-only workers that run no checks (specialist, research, ChatGPT delegate): `spawn_agent` with the brief line as `message`, `fork_turns: "none"`, `model`, `reasoning_effort`, and a `task_name` normalized to lowercase letters, digits and underscores, unique per run (`<run>_<role>_<n>`). Write the returned handle to `state.json`. Finish is a reply only, saved to `reports/<name>.md`. A child runs in the user's checkout: compare `git status --porcelain` there before the spawn and after the reply, ignoring paths this run made; any other difference is logged verbatim, reported, and a Hard decision, not an automatic stop.
- Start block (`references/worker-contracts.md`): no base switch; it checks toplevel, merge-base and `pwd`, and fails closed.

## Replies, resume and stop

- Write the text to `<run dir>/briefs/<name>-reply-<n>.md` (reply id `reply-<n>`; send-backs `-fixup`, `-wave<n>`), opening with the re-entry line. Headless: escalated `codex.cmd exec resume <thread_id> --json -o <wt>/.orchestrator-codex/last.md "Read <reply path> and follow it."`, only after that thread's previous exec session exited. Spawned: `followup_task`.
- Re-entry line:

```text
Before anything else: run `pwd` and `git branch --show-current`; they must be <worktree> and <branch>. If not, do nothing else and reply with an ASK.
```

- Stop: headless, Ctrl-C (`\u0003`) through `write_stdin` on the `tty: true` session, then confirm exit (unverified); spawned, `interrupt_agent`.
- Remove each worktree you created (escalated `git -C <user's checkout> worktree remove --force <wt>`) when its review closes; lead worktrees stay until the gate.

## Waiting

No wake exists. A headless worker dies with the session that launched it, so the coordinator never ends a turn while a headless worker runs. Poll exec sessions with an empty `write_stdin` (`yield_time_ms` up to 300000) and children with `wait_agent` (up to 3600000; short while exec sessions run), alternating, writing the log and `state.json` between polls. On exit, save `last.md` at once. No wrapper scripts or `sleep` loops; `list_agents` lists children.

Asking the user meanwhile: with `request_user_input_async` in your tool list, ask with it and keep polling; the answer arrives as a new user message. Without it, or with no answer yet: park the item in `pending_gates`, tell the raising worker to park it, let every headless worker settle (ASK, DONE or exit), write `state.json`, then end the turn with the question; resume workers with `codex exec resume` after the answer.

## Check-runner

Plain `git -C <wt>` fails in your sandbox (dubious ownership). Head, log, diff and porcelain checks: `git -c safe.directory=<wt> -C <wt> --no-optional-locks <command>`, logged coordinator-run; porcelain lines that are only global-excludes noise are named as such, never dropped. Branch heads also read from your checkout (`git rev-parse <branch>`).

Tests run in a check-runner: escalated `codex.cmd exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/check-<n>.md "Your brief is <path>. Read it and follow it exactly."`. Its brief is a fixed command list: per command, raw stdout and stderr to `.orchestrator-codex/check-<n>-<k>.out`, the exit code to `.orchestrator-codex/check-<n>-<k>.exit`, nothing else. Read those files yourself (its transcript is a claim, not evidence), copy them to `reports/<name>-check<n>/`, log the counts as run by the check-runner.

## Outside agent

Outside reviewers, challengers and lenses: escalated `claude -p` with `workdir` = a detached review worktree at the reviewed SHA:

```text
claude -p --model <value> --effort <lvl> --tools "Read,Grep,Glob" --strict-mcp-config --disable-slash-commands --permission-mode dontAsk --allowedTools Read Grep Glob --output-format json "Your brief is <absolute brief path>. Read it and follow it exactly."
```

Omit `--model` without a roster value. Read tools only, enforced by the tool set, not permissions alone. It reviews by reading; its `Verify with:` runs in a check-runner in that worktree. Save the JSON result's text to `reports/<name>.md`. It reports or uses any tool beyond Read, Grep, Glob (and a read-only advisor), or the CLI rejects the flags: `reduced coverage: same-vendor review (outside reviewer tools not restricted)`. Missing (`claude --version`), refused, or failing after one restart: same-vendor fallback (`references/model-routing.md`). Never an unrestricted reviewer; never a cross-model pass.

## Accepted risks

- Gate timing: without `request_user_input_async`, a gate question waits for running headless workers to settle.
- One approval prompt per escalated command (roughly 10 to 20 per standard run), and the `--add-dir` restart.
- The runs dir is writable by you and your spawned children.
- Unverified live: the writer path from an interactive coordinator, escalated `claude -p`, Ctrl-C stop, async answers mid-poll, a check-runner on a real suite, macOS.
