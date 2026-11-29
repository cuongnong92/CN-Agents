# Run records

What the coordinator writes per run, worker lifetime rules, and resume.

## Run directory

`~/.orchestrator-codex/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` (this is `{{run_dir}}` in the briefs, `<run dir>` elsewhere). On Windows `~` is `%USERPROFILE%`; use the absolute long path everywhere, never temp.

- `<repo-slug>`: the repo's top-level directory name, lowercased, non-alphanumerics replaced by `-`.
- `<task-slug>`: 3 to 6 English words from the request (translate a non-English one), same rule; it becomes branch names (`<run>`).

Contents:

| Path | Holds |
|---|---|
| `decisions.md` | The decision log (format below). |
| `state.json` | Run state for resume (schema below). |
| `roster.json` | The run copy of the roster (`references/model-routing.md`). |
| `briefs/` | Every worker brief, reply, fix-up, restart and review-wave message, as sent, `preflight.md`, and each ASK copy (`<name>-ask<n>.md`). |
| `reports/` | The saved report per worker (`<name>.md`), reviewer diffs (`<name>.diff`) and check-runner output (`<name>-check<n>/`). |
| `docs-drafts/` | Glossary and ADR drafts (`references/research-and-clarify.md`). |
| `frontier.md` | Every self-grill frontier round, with each question's route. |
| `clarified-brief.md` | The research and clarify outcome. |
| `contract-base.txt` | DAG runs: the frozen contract head SHA. |

Create the directory, `decisions.md`, `state.json` and `<run dir>/roster.json` at step 1 (Start), before any worker starts; writing `state.json` is the run-root write test; the run dir is the run. Write every run record and brief with your file-writing tool, never with a heredoc, a script fed by one, or an escalated command. Workers never write into the run dir.

## decisions.md

One line per entry, appended in time order, in the template under `## Log` in SKILL.md: shell-clock times, written with your file tool. Re-read it after a compaction or resume.

- Mechanical entries are optional; Taste, Hard and Gate entries are required.
- Hard entries log `advisor: none (orchestrator-codex has no advisor)` and the evidence weighed; no worker's advice substitutes.
- Gate entries record what was asked, when, how (`request_user_input_async` or end of turn), and the answer.
- Also log: size class, preflight result and tool names, rejected reports, ChatGPT not consulted and the research route taken, missing or reduced review coverage, accepted risks, stall triggers, launch checks, porcelain differences in the user's checkout, and `finding -> verdict` for each fix you check.

## state.json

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

Field notes:

- `repo`: absolute path of the user's checkout. `task`: the user's request, one line. `user_language`: the language of that request; every message to the user uses it, after a resume too.
- `mechanism`: `codex-exec` (headless `codex exec`, check-runners included), `spawn` (a `spawn_agent` child) or `claude-p` (the outside reviewer). `handle`: the `thread_id` plus exec session id, the spawn handle, or the `claude -p` session id; a convenience, never the only record.
- `base_sha`: full SHA the first workstream started from; `base_ref`: the full SHA each worktree was created at.
- `branch` and `worktree`: the ones you created, confirmed by the worker's report. `head_sha`: the validated head; empty until then.
- `status`: `asking`, its session ended with an ASK; `parked`, the whole workstream waits on a gate item or Hard decision (a lead that parked one item stays `running`).
- `review_waves`: layer-3 waves sent to that lead (at most 2; `references/review-and-parallel.md`).
- `reviews`: every non-lead worker (challenger, reviewer, lens, check-runner, specialist, ChatGPT delegate) and what it covers. `reduced`: a same-vendor fallback ran it. Optional `"workstream"` (reviewed) and `"fixed_by"` (the later chained workstream fixing its findings).
- `updated_at`: ISO 8601 with timezone, from the shell clock at write time (`date`; `Get-Date -Format o`), never estimated.

Write after every dispatch and settle: each start (before the first poll), each ASK, each validated or rejected report, each approval reply, each review wave, each phase change, each gate asked or answered. After layer 0, `phase` returns to `dispatch`. Rewrite the whole file each time.

After the user approves a gate item: run the command, record the answer in `decisions.md`, clear the item from `pending_gates`, and set `phase` to `done` when none remain. Once the gate is answered, remove the lead and integrator worktrees this run created (escalated, justified: `git -C <user's checkout> worktree remove <wt>`; not gated); branches stay. The final report lists any left with its remove command.

## Lifetime rules

- Write each worker's `handle`, `mechanism`, worktree and branch into `state.json` before the first poll.
- Durable state lives in the run dir, not in ignored worktree files: at every handoff (each ASK, each report, each reviewer exit) copy the ASK text and its context file to `briefs/<name>-ask<n>.md`, every report to `reports/<name>.md`, and the branch and head SHA to `state.json`.
- A `thread_id` stays resumable with `codex exec resume` from any later session. Exec session ids and spawned children die with your session, as do headless workers.
- Same-worktree resume only after a confirmed exit: its exec session reported exit, a stop was confirmed, or `state.json` records it as `asking` or `done` with its ASK or report copied into the run dir; then resume works from any later session. An ended coordinator session alone confirms nothing.
- Liveness unverifiable (a worker still `running` with no confirmed exit, e.g. after a crash or in a new session): leave that worktree untouched, never start or resume a second agent in it, log and report it. Recovery is the Restart procedure (`references/model-routing.md`) in a NEW worktree from the branch's last commit (`-retry<n>` branch, Hard decision, logged), never in the old one.
- Missing worktree (deleted, or a crash): reconstruct it from the branch, never from memory: `git worktree add -b <branch>-retry<n> <wt> <branch head SHA>`, plus a Restart block built from the run-dir copies.

## Resume

Run when `/orchestrator-codex` starts and may continue an interrupted run.

1. Find the run: scan `~/.orchestrator-codex/runs/<repo-slug>/*/state.json` for `phase != "done"`.
   - With `resume`: take the newest `updated_at`. If none, tell the user (in the language of their message) and stop.
   - Without `resume` (a task is given): take only a run whose `task` matches the request. If none matches, start a new run.
2. Read `state.json`, `<run dir>/roster.json` and the tail of `decisions.md`. Then read each workstream: `git rev-parse <branch>` from your checkout, its report, `ask.md` and `last.md` by path.
3. Reconcile each workstream:
   - `reports/<name>.md` saved, or a complete report in the worktree: save it and re-run `## Validating a report` (`references/coordinator-checks.md`) if `head_sha` is empty, then mark it `done` or `failed`.
   - Exit confirmed (lifetime rules above): resume it with `codex exec resume <thread_id>` and the re-entry line.
   - Otherwise: liveness unverifiable, per the lifetime rules above.
   - `pending` with no `handle`: start it normally.
4. Re-ask every `pending_gates` item the user has not answered.
5. Continue from `phase`, and never re-dispatch settled work: a `done` workstream keeps its branch and head, and a `failed` one is retried only through the normal escalation (`references/model-routing.md`, `## Escalation`).
6. Log a `Mechanical` entry "resumed at <phase>" and write `state.json`.
