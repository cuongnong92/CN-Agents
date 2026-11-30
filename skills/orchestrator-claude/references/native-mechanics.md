# Native mechanics

How the coordinator starts, follows up, stops and waits for workers with Claude Code's own tools. Verified on Claude Code 2.1.332 (Windows 11); macOS not probed. Facts below are the ones this skill relies on; do not assume more.

## Tools

Checked at step 1 (Start), before any worker starts:

- `Agent` with the `isolation` parameter (spawns workers). Parameters: `description`, `prompt`, `subagent_type`, `model`, `effort`, `isolation`. It has no name and no background parameter: every subagent runs in the background, the call returns an agent id at once, and the result arrives as a task notification in a later turn.
- `SendMessage` and `TaskStop` (they may be deferred: load them by name through tool search).
- `Bash` with `run_in_background: true`: the command runs detached and its exit arrives as a task notification.
- `claude --version` (self) and `codex --version` (the outside agent; failure means the same-vendor fallback, `references/review-and-parallel.md`).

A missing `Agent` isolation or `SendMessage`: tell the user (in their language) and stop. Never let a writer share the user's checkout instead.

Never pass --dangerously-skip-permissions, bypassPermissions, --dangerously-bypass-approvals-and-sandbox, danger-full-access or --approve-for-me.
Never use the Workflow tool: it needs the user's explicit opt-in.
No agent teams, no `isolation: "remote"`, no cloud sessions, and no standing permission proposed to the user.

## Spawning a worker

Prompt, always: "Your brief is `<absolute brief path>`. Read it and follow it exactly." Briefs live in the run dir; workers never write there. Pass `model` only when the roster run copy gives a value the session's own `Agent` schema lists, `effort` per `references/model-routing.md`. Start several ready workers with several `Agent` calls in one message.

- Writers (lead, integrator): `isolation: "worktree"`. The worktree is created at `<main checkout>/.claude/worktrees/agent-<id>` on branch `worktree-agent-<id>`, where the main checkout is the parent of `git rev-parse --git-common-dir`, even when you run in a linked worktree. It starts at the default branch tip, not at your HEAD, so the worker switches to the base SHA itself (Start block). A worktree with a clean status and no new commits is removed with its branch as soon as the turn ends, which is why the start commit comes before anything else, an early ASK included. Kept worktrees can be swept after `cleanupPeriodDays`; branches live in the common `.git`.
- An advisor-fallback consult replies in a later turn: record the pending Hard decision in `reviews` (`of`: the decision) and the log; decide in the turn its reply arrives.
- Read-only workers that run no checks (specialist, research, advisor fallback, ChatGPT delegate): no isolation. They start in the user's checkout, and `cd` does not persist between their Bash calls, so they read by absolute path and finish with a reply only (no report file). Run `git -C <user's checkout> status --porcelain` before the dispatch and after the reply and compare them, ignoring `.claude/worktrees/`. Any other difference (the user may edit their own checkout mid-run) is logged verbatim, named in the final report, and a Hard decision; not an automatic stop.
- Workers that run checks get a worktree: writers as above, reviewers per `## Reviewer Start` below or the outside agent.

## Start block

Every writer brief carries it, filled (the Lead brief has it verbatim; keep the two identical). `{{user_checkout}}` is your cwd; `{{main_checkout}}` is the parent of `git rev-parse --git-common-dir`; they differ when you run in a linked worktree.

```text
Start (before anything else, an early ASK included; check each step's output):
1. Identity: `git rev-parse --show-toplevel` is not the user's checkout ({{user_checkout}}) and is
   under {{main_checkout}}/.claude/worktrees/.
2. `git switch -c {{branch}} {{base_ref}}`
3. `git commit --allow-empty -m "start {{workstream}}"`
4. `git merge-base HEAD {{base_ref}}` equals `git rev-parse {{base_ref}}`.
5. Record `pwd` and `git branch --show-current` as the report's Worktree and Branch.
Fail closed: if any step fails, write nothing else and end your turn with an ASK naming the
failed step and its output.
```

Step 1 keeps a writer out of the user's checkout; step 3 keeps the worktree alive through an early ASK. `{{branch}}` is `<run>-<workstream>` (a retry: `<run>-<workstream>-retry<n>` from the last commit SHA). A fail-closed ASK: dispatch a fresh worker and never resume that one. The start commit is the lead's own; reviewers ignore empty commits.

## Reviewer Start

Same-vendor fallback reviewers (an `Agent` with `isolation: "worktree"`): step 1 of the Start block, then `git switch --detach {{head_sha}}`; no start commit, no file in the repo. The report is the final reply, saved by you at once; its worktree is removed after it ends (clean, no commits). Then validate it without the worktree: its reply's head SHA and every green must name the `sha` recorded in `reviews`; that settles validation steps 3 and 6, and is never a reason for a fresh reviewer.

## Re-entry line

Every `SendMessage` to a worker with a worktree opens with:

```text
Before anything else: run `pwd` and `git branch --show-current`; they must be <worktree> and <branch>. If not, do nothing else and reply with an ASK.
```

A resumed worker's cwd is its worktree only while that worktree exists; otherwise it is your checkout. Leads paste their worktree path, this check and the Rules block into every implementer prompt (nested subagents' cwd is not probed).

## Follow-up and stop

- Reply or send back: write the text to `{{run_dir}}/briefs/<name>-reply-<n>.md` (reply id `reply-<n>`; send-backs `-fixup`, `-wave<n>`), then `SendMessage(to: <agent id>)`: the re-entry line, the reply id, the new `Attempt: <n>`, and "Read <absolute path> and follow it." The worker resumes with its context. For a reply-only helper (no worktree; ASK inline per `references/worker-contracts.md`), omit the re-entry line. Send only after a confirmed exit (`## Lifetime rules` in `references/run-records.md`).
- Agent ids work only within this coordinator session; assume none survive into a new one (`references/run-records.md`).
- Stop: `TaskStop(task_id: <agent id or background task id>)`, then confirm it stopped before any retry.
- Take the branch from the worker's report, never from the notification.

## Outside agent

The `codex` CLI runs layers 0, 3 and 4. Create a detached review worktree at the reviewed head, then run the reviewer as a background Bash command (`run_in_background: true`), each one line:

```text
git -C <user's checkout> worktree add --detach <wt> <head_sha>
codex exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-claude/last.md -m <id> -c model_reasoning_effort=<lvl> "Your brief is <absolute brief path>. Read it and follow it exactly."
```

- `<wt>` is `~/.orchestrator-claude/worktrees/<repo-slug>/<name>`, expanded to an absolute long path from the home directory; never under the OS temp dir.
- `-m` (always a permitted id) and `-c` (effort) per `references/model-routing.md`.
- `-s workspace-write` with `-C <wt>` confines the reviewer's writes (tool caches) to the review worktree.
- The background command's stdout is the event stream: its first line is `thread.started` with a `thread_id`. `last.md` holds only the final message.
- Create `<wt>/.orchestrator-claude/` before the run (any shell or your file tool). The exit notification wakes you: save `last.md` to `{{run_dir}}/reports/<name>.md` at once.
- When the review closes: cleanup per `references/review-and-parallel.md` (plain `git worktree remove`, never `--force`).

## Waiting

After any dispatch, write `state.json` (each agent id and each background task id) and end your turn; notifications wake you. Never sleep or poll in a loop. Launch, stall and stop checks: `references/coordinator-checks.md`. Lifetime rules (handles, confirmed exit, liveness unverifiable, durable copies): `references/run-records.md`.
