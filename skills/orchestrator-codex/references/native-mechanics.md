# Native mechanics

Verified on codex-cli 0.172.0 (Windows 11).

Never pass --dangerously-skip-permissions, bypassPermissions, --dangerously-bypass-approvals-and-sandbox, danger-full-access or --approve-for-me.
Never offer a prefix_rule: a reusable prefix would match any target or policy.

## Start preflight

At step 1 (Start), in order, before any worker:

1. Tools: `spawn_agent`, `wait_agent`, `followup_task`, `interrupt_agent`, `list_agents`, and `exec_command` with `sandbox_permissions`. Names drift: map by description; log the names used. Missing: stop and tell the user.
2. Shell: `<codex>` in every command is `codex.cmd` on Windows, `codex` elsewhere.
3. Paths: build paths from the home directory (`$HOME`, `$env:USERPROFILE`), long path form; never use temp.
4. Run-root write test: write the run dir's `state.json` under `~/.orchestrator-codex/runs` with the default sandbox. Denied: stop, write records nowhere else, and tell the user to restart Codex from the repo with `codex --add-dir <absolute path of ~/.orchestrator-codex/runs>` (only `runs`, never its parent; persisting it in config is the user's choice, Gate).
5. Real launch (after the roster), challenge-response: write a random word into `<run dir>/briefs/preflight.md`; then four escalated commands, justification per command `preflight-<n>: worktree add|mkdir|launch|remove <wt>`: `git worktree add --detach <wt> <base_sha>` at `~/.orchestrator-codex/worktrees/<repo-slug>/<run>-preflight-<n>` (`<n>`: next unused for this run, not `attempt`), `mkdir`, standard tier `<codex> exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "Read <run dir>/briefs/preflight.md and reply with its one word."`. Pass: `thread.started` in its output and the word, read by you from `last.md`, matches exactly. Remove the worktree (refused: kept, reported). Refused or failing: stop, tell the user why the skill needs it; never fall back to writers in your workspace.

## Escalation

Every escalated command (worktree add or remove, `mkdir`, launch, resume, outside review, check-runner) is one `exec_command` with `sandbox_permissions: "require_escalated"` and its own `justification: "<worker>: <action> <path>"`, one per command, never shared: a one-shot approval, never a reusable rule. Every new session fixes `-s workspace-write` (`exec resume` takes no `-s`); never `--ephemeral` (resume needs the session file).

After each `git worktree add`, before any `-o` into it: `mkdir <absolute wt path>/.orchestrator-codex`, one line valid in PowerShell and bash (forward slashes; no `-p` or `&&`).

## Workers

Prompt, always: "Your brief is `<absolute brief path>`. Read it and follow it exactly."

- Writers (lead, integrator) and every worker that runs checks: three escalated commands (`yield_time_ms` 30000, `tty: true`), justification per command `<name>: worktree add|mkdir|launch <wt>`:

```text
git -C <user's checkout> worktree add -b <run>-<workstream> <wt> <base_sha>
mkdir <wt>/.orchestrator-codex
<codex> exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "Your brief is <absolute brief path>. Read it and follow it exactly."
```

  `<wt>` is `~/.orchestrator-codex/worktrees/<repo-slug>/<name>`, absolute. Same-vendor reviewers: `worktree add --detach <wt> <head_sha>` (justification `<name>: worktree add <wt>`). A headless lead's own `spawn_agent` children inherit its worktree. Never spawn a writer: a child runs in your cwd and sandbox.
- Handle: launch record (with exec session id) per `## Lifetime rules` (`references/run-records.md`); never relaunch while the first launch's state is unknown.
- Read-only workers that run no checks (specialist, research, ChatGPT delegate): `spawn_agent` with the brief line as `message`, `fork_turns: "none"`, `model`, `reasoning_effort`, and a `task_name` of lowercase letters, digits and underscores, unique per run (`<run>_<role>_<n>`). Finish is a reply only, saved to `reports/<name>.md`. A child runs in the user's checkout: compare `git status --porcelain` there before the spawn and after the reply, ignoring paths this run made; any other difference is logged verbatim, reported, and a Hard decision, not an automatic stop.
- Start block: `references/worker-contracts.md` (no base switch; fails closed).

## Replies, resume and stop

- Write the text to `<run dir>/briefs/<name>-reply-<n>.md` (reply id `reply-<n>`; send-backs `-fixup`, `-wave<n>`), opening with the re-entry line and the new `Attempt: <n>`. Headless: escalated `<codex> exec resume <thread_id> --json -o <wt>/.orchestrator-codex/last.md -m <id> -c model_reasoning_effort=<lvl> "Read <reply path> and follow it."` (justification `<name>: resume <wt>`), only after that thread's previous exec session exited. Spawned: `followup_task`, no re-entry line.
- Re-entry line:

```text
Before anything else: run `pwd` and `git branch --show-current`; they must be <worktree> and <branch>. If not, do nothing else and reply with an ASK.
```

- Stop: headless, Ctrl-C (`\u0003`) through `write_stdin` on the `tty: true` session, then confirm exit (unverified); spawned, `interrupt_agent`. Only on a handle from your own session.

## Waiting

A headless worker dies with its launching session: the coordinator never ends a turn while a headless worker runs. Poll exec sessions with an empty `write_stdin` (`yield_time_ms` up to 300000) and children with `wait_agent` (up to 3600000; short while exec sessions run), alternating, writing the log and `state.json` between polls. On exit, save `last.md` at once. No wrapper scripts or `sleep` loops.

Asking the user meanwhile: with `request_user_input_async`, ask and keep polling. Otherwise, or with no answer yet: park the item in `pending_gates`, tell the raising worker to park it, let every headless worker settle, write `state.json`, then end the turn with the question; resume workers with `<codex> exec resume` after the answer.

## Check-runner

Plain `git -C <wt>` fails in your sandbox. Head, log, diff and porcelain checks: `git -c safe.directory=<wt> -C <wt> --no-optional-locks <command>`, logged coordinator-run. Branch heads and diffs also read from your checkout, no approval (`git rev-parse <branch>`, `git diff`).

Tests run in a check-runner: a launch as in `## Workers` (justification `<name>: check-runner <wt>`; standard tier, effort its tier's level per `references/model-routing.md`) with `-o <wt>/.orchestrator-codex/check-<n>.md` and its fixed brief (`references/worker-contracts.md`). Before it, record that worktree's `rev-parse HEAD` (equal to the SHA under check) and `status --porcelain --untracked-files=no` (empty): a dirty or moved tree rejects the run; `<n>` is new per run, so each command gets a fresh `check-<n>-<k>.out` and `.exit`. After its exit, re-read both: a changed HEAD or tracked file voids the run. Read every `.out` and `.exit` yourself: an incomplete `.out`/`.exit` pair or a missing or non-zero `.exit` fails that command. Copy them to `reports/<name>-check<n>/`; log the counts as run by the check-runner.

## Outside agent

Outside reviewers, challengers and lenses: escalated `claude -p` (justification `<name>: outside review <wt>; managed hooks still run`) with `workdir` = a detached review worktree at the reviewed SHA (justification `<name>: worktree add <wt>`):

```text
claude -p --safe-mode --model <value> --effort <lvl> --tools "Read,Grep,Glob" --strict-mcp-config --disable-slash-commands --permission-mode dontAsk --allowedTools Read Grep Glob --output-format json "Your brief is <absolute brief path>. Read it and follow it exactly."
```

`--safe-mode` skips project hooks (probed). It cannot run git: for reviewers and lenses, save `git diff <base>..<head>` (wave 2: `<old>..<new>`; integration: its range) to `reports/<name>.diff` and name it in `{{inputs}}`. Its `Verify with:` check-runner in that worktree finishes before the reviewer launches. Save the JSON result's text to `reports/<name>.md`. It reports or uses any tool beyond Read, Grep, Glob (and a read-only advisor), or the CLI rejects the flags: `reduced coverage: same-vendor review (outside reviewer tools not restricted)`.

## Accepted risks

- Gate timing: without `request_user_input_async`, a gate question waits for running headless workers to settle.
- One approval prompt per escalated command, and the `--add-dir` restart.
- The runs dir is writable by you and your spawned children.
- Managed policy and managed-plugin hooks still run under `--safe-mode`.
- Unverified live: the `info/exclude` write, `-o` creating parent directories, the writer path from an interactive coordinator, escalated `claude -p` from Codex, `--safe-mode` skipping user hooks and plugins, Ctrl-C stop, async answers mid-poll, a check-runner on a real suite, macOS.
