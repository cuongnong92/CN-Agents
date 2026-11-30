# Run records

## Run directory

`~/.orchestrator-codex/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` (this is `{{run_dir}}` in the briefs, `<run dir>` elsewhere). On Windows `~` is `%USERPROFILE%`; use the absolute long path everywhere, never temp.

- `<repo-slug>`: the repo's top-level directory name, lowercased, non-alphanumerics replaced by `-`.
- `<task-slug>`: 3 to 6 English words from the request (translate a non-English one), same rule; it becomes branch names (`<run>`).
- A directory that already exists gets `-2`, `-3`, ... appended; never reuse one.

Contents: `decisions.md`, `state.json`, `roster.json` (run copy), `briefs/` (everything sent, `preflight.md`, ASK copies `<name>-ask<n>.md`), `reports/` (reports, diffs `<name>.diff`, check output `<name>-check<n>/`, archived artifacts), `docs-drafts/`, `frontier.md`, `clarified-brief.md` (`references/research-and-clarify.md`), `contract-base.txt` (DAG).

Create the directory, `decisions.md`, `state.json` and `<run dir>/roster.json` at step 1 (Start), before any worker; writing `state.json` is the run-root write test. Before the preflight launch, add `.orchestrator-codex/` to `<git common dir>/info/exclude` (file tool; denied: log it, and expect every plain remove refused). Write every run record and brief with your file-writing tool, never with a heredoc, a script fed by one, or an escalated command. Workers never write into the run dir.

## decisions.md

One line per entry, appended in time order, in the template under `## Log` in SKILL.md: shell-clock times, written with your file tool. Re-read it after a compaction or resume.

- Mechanical entries are optional; Taste, Hard and Gate entries are required.
- Hard entries log `advisor: none (orchestrator-codex has no advisor)` and the evidence weighed; no worker's advice substitutes.
- Gate entries record what was asked, when, how (`request_user_input_async` or end of turn), and the answer.
- Also log: size class, preflight result and tool names, rejected reports, ChatGPT not consulted and the research route, missing or reduced review coverage, accepted risks, stall triggers, launch checks, user-checkout porcelain differences, and `finding -> verdict` per checked fix.

## state.json

```json
{"repo": "", "common_dir": "", "task": "", "user_language": "", "phase": "recon|clarify|dispatch|review|integrate|gate|done",
 "size": "trivial|small|standard|large|research", "base_sha": "",
 "workstreams": [{"name": "", "mechanism": "", "handle": "", "agent": "", "model": "", "effort": "",
   "branch": "", "worktree": "", "base_ref": "", "deps": [], "head_sha": "",
   "status": "pending|running|asking|done|failed|parked", "review_waves": 0}],
 "reviews": [{"name": "", "mechanism": "", "handle": "", "of": "", "sha": "", "worktree": "",
   "status": "running|done|unavailable|reduced", "workstream": "", "fixed_by": ""}],
 "pending_gates": [{"item": "", "asked_at": ""}], "updated_at": ""}
```

Field notes:

- `repo`: canonical absolute path of the user's checkout (`git rev-parse --show-toplevel`); `common_dir`: its absolute `git rev-parse --git-common-dir`. `task`: the request, one line. `user_language`: the request's language, for every message to the user.
- `mechanism`: `codex-exec` (headless, check-runners included), `spawn` or `claude-p`. `handle`: the launch record and `thread_id`, the spawn handle, or the `claude -p` session id; never the only record.
- `base_sha`: the first workstream's start SHA; `base_ref`: each worktree's creation SHA (full).
- `branch` and `worktree`: the ones you created, confirmed by the worker's report. `head_sha`: the validated head; empty until then.
- `status`: `asking`, its session ended with an ASK; `parked`, the whole workstream waits on a gate item or Hard decision (a lead that parked one item stays `running`). `review_waves`: layer-3 waves sent to that lead.
- `reviews`: every non-lead worker (reviewers, check-runners, specialists, delegates) and what it covers; `sha`: the reviewed SHA; `reduced`: a same-vendor fallback ran it; optional `"workstream"` (reviewed) and `"fixed_by"` (the chained workstream fixing its findings).
- `updated_at`: ISO 8601 with timezone, from the shell clock at write time, never estimated.

Write after every dispatch and settle: each start, ASK, validated or rejected report, each approval reply, review wave, phase change, gate asked or answered. After layer 0, `phase` returns to `dispatch`. Rewrite the whole file each time.

Gate answers: log the answer and clear the item from `pending_gates`; a mid-run answer keeps `phase`. You run an approved command only for run work (push, PR, merge, a worker's shared-state action); user-owned actions (install scripts, persisted rules or permissions, global config, credentials) go to the user as exact commands. `phase` becomes `done` only after the final report, with nothing pending.

Cleanup, only after the terminal review closed and every worker's exit is confirmed: archive each worktree's declared artifacts (report, `last.md`) into `reports/`, then plain `git -C <user's checkout> worktree remove <wt>` (escalated) for each lead and integrator worktree (and any review worktree left) this run created, never `--force`; branches stay. Ignored run files (`.orchestrator-codex/` in info/exclude) do not block it. A refused (dirty) worktree is kept, logged, and listed in the final report with its contents and remove command.

## Lifetime rules

- Record each launch (worker, worktree, command, exec session id) in `state.json` before the first poll; add the `thread_id` when `thread.started` appears.
- Durable copies in the run dir, never only in worktree files: at every handoff (ASK, report, reviewer exit) copy the ASK text and its context file to `briefs/<name>-ask<n>.md`, every report to `reports/<name>.md`, and the branch and head SHA to `state.json`.
- A `thread_id` stays resumable (`codex exec resume`) from any later session; exec sessions, spawned children and headless workers die with yours.
- Same-worktree resume only after a confirmed exit: its exec session reported exit, a stop was confirmed, or `state.json` records it `asking` or `done` with its ASK or report copied into the run dir. An ended coordinator session alone confirms nothing.
- Untrusted handle (an ended session's exec session or child, or exit unconfirmed): never `write_stdin`, Ctrl-C, `interrupt_agent` or `codex exec resume` it; reconcile passively, from files and git.
- Liveness unverifiable (a worker still `running` with no confirmed exit): leave that worktree untouched, never start or resume a second agent in it, log and report it. Recovery is the Restart procedure (`references/model-routing.md`) in a NEW worktree from the branch's last commit (Hard decision, logged).
- Missing worktree: `git worktree add -b <branch>-retry<n> <wt> <branch head SHA>`, plus a Restart block from the run-dir copies, never from memory.

## Resume

When `/orchestrator-codex` may continue an interrupted run:

1. Find the run: scan `~/.orchestrator-codex/runs/<repo-slug>/*/state.json` for `phase != "done"`, keeping only runs whose `repo` and `common_dir` equal this checkout's (canonical, absolute).
   - With `resume`: take the newest `updated_at`. None: tell the user, in their language, and stop.
   - Without `resume`: take only a run whose `task` matches the request; none matches, start a new run.
2. Read `state.json`, `<run dir>/roster.json` and the tail of `decisions.md`, then, passively, each worker's `git rev-parse <branch>`, report, `ask.md` and `last.md` by path.
3. Reconcile liveness first, for every workstream, review and check-runner:
   - Exit confirmed (lifetime rules): a report counts only if it is that attempt's (branch and worktree match `state.json`) and its head SHA equals `git rev-parse <branch>` (reviews: their `sha`). Save it and run `## Validating a report` (`references/coordinator-checks.md`), even when `head_sha` is set; mark it `done` or `failed`. No report: `<codex> exec resume <thread_id>` with the re-entry line.
   - Exit unconfirmed: liveness unverifiable; never accept its report or check output. A review or check-runner: a fresh one in a new detached worktree at its `sha`.
   - Worktree gone: its Restart brief in a fresh worker. `pending` with no `handle`: start it normally.
4. Re-ask every `pending_gates` item the user has not answered.
5. Continue from `phase`, and never re-dispatch settled work: a `done` workstream keeps its branch and head; a `failed` one is retried only through `## Escalation` (`references/model-routing.md`).
6. Log a `Mechanical` entry "resumed at <phase>" and write `state.json`.
