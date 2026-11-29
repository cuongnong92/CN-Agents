# Run records

What the coordinator writes for every run, the lifetime rules for workers, and how a new session resumes a run.

## Run directory

`~/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` (this is `{{run_dir}}` in the briefs, `<run dir>` elsewhere). On Windows `~` is `%USERPROFILE%`; use the absolute path everywhere.

- `<repo-slug>`: the repo's top-level directory name, lowercased, non-alphanumerics replaced by `-`.
- `<task-slug>`: 3 to 6 English words from the request (translate a non-English one), same rule; it becomes branch names (`<run>`).

Contents:

| Path | Holds |
|---|---|
| `decisions.md` | The decision log (format below). |
| `state.json` | Run state for resume (schema below). |
| `roster.json` | The run copy of the roster (`references/model-routing.md`). |
| `briefs/` | Every worker brief, reply, fix-up, restart and review-wave message, as sent, and each ASK copy (`<name>-ask<n>.md`). |
| `reports/` | The saved report per worker (`<name>.md`). |
| `docs-drafts/` | Glossary and ADR drafts (`references/research-and-clarify.md`, `## 6. Docs drafts`). |
| `frontier.md` | Every self-grill frontier round, with each question's route. |
| `clarified-brief.md` | The research and clarify outcome. |
| `contract-base.txt` | DAG runs: the frozen contract head SHA. |

Create the directory, `decisions.md`, `state.json` and `<run dir>/roster.json` at step 1 (Start), before any worker starts; the run dir is the run (no separate run id). Write every run record and brief with your file-writing tool, never with a heredoc or a script fed by one. Workers never write into the run dir.

## decisions.md

One line per entry, appended in time order, in the template under `## Log` in SKILL.md: shell-clock times, written with your file tool (rewrite or Edit). Re-read that template after a compaction or resume.

- Mechanical entries are optional; Taste, Hard and Gate entries are required.
- Hard entries name the advisor consult made in the same turn (or the advisor-fallback worker's report) and its view; earlier or conditional advice does not count, except where `## Advisor caps` (`references/coordinator-checks.md`) lets you skip it: log `advisor: n/a`.
- Gate entries record what was asked, when, and the user's answer once it arrives.
- Also log: size class, rejected reports, ChatGPT not consulted and the research route taken, missing or reduced review coverage, accepted risks, stall triggers, launch checks, porcelain differences in the user's checkout, and `finding -> verdict` for each fix you check.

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

- `repo`: absolute path of the user's checkout. `task`: the user's request, one line. `user_language`: the language of that request (e.g. `en`, `ja`); every message to the user uses it, after a resume too.
- `mechanism`: `agent` (an `Agent` subagent) or `bash-codex` (a background `codex exec`). `handle`: the agent id, or the background task id; a convenience, never the only record.
- `base_sha`: full SHA the first workstream started from; `base_ref`: the full SHA each workstream's Start block switched to.
- `branch` and `worktree`: from the worker's report, never from the notification. `head_sha`: the validated head; empty until then.
- `status`: `asking` means the worker's turn ended with an ASK; `parked` means the whole workstream waits on a gate item or a Hard decision; a lead that parked one item and keeps working stays `running`.
- `review_waves`: layer-3 waves sent to that lead (at most 2; `references/review-and-parallel.md`).
- `reviews`: every non-lead worker (challenger, reviewer, lens, specialist, advisor fallback, ChatGPT delegate) and what it covers. `reduced`: a same-vendor fallback ran it. Optional `"workstream"`: the workstream it reviews; `"fixed_by"`: the later chained workstream whose lead fixes its findings.
- `updated_at`: ISO 8601 with timezone, from the shell clock at write time (`date`; `Get-Date -Format o`), never estimated.

Write after every dispatch and settle: each start, each ASK, each validated or rejected report, each approval reply, each review wave, each phase change, each gate asked or answered. After layer 0, `phase` returns to `dispatch`. Rewrite the whole file each time, and set `updated_at`.

After the user approves a gate item: run the command, record the answer in `decisions.md`, clear the item from `pending_gates`, and set `phase` to `done` when none remain. Once the gate is answered, remove the lead and integrator worktrees this run created (`git worktree remove <path>`; not gated); branches stay. The final report lists any left with its remove command.

## Lifetime rules

- Write each worker's `handle`, `mechanism`, worktree and branch into `state.json` before ending the turn.
- Durable state lives in the run dir, not in ignored worktree files: at every handoff (each ASK, each report, each reviewer exit) copy the ASK text and its context file to `briefs/<name>-ask<n>.md`, every report to `reports/<name>.md`, and the branch and head SHA to `state.json`.
- Agent ids work for `SendMessage` only within this coordinator session; assume none survive into a new session.
- Same-worktree resume only after a confirmed exit: `SendMessage` to a worker only when its old turn is confirmed gone (the notification arrived, or `TaskStop` succeeded).
- Liveness unverifiable (no notification to read, exit not confirmed, e.g. after a crash or in a new session): leave that worktree untouched, never start or resume a second agent in it, log and report it. Recovery is the Restart procedure (`references/model-routing.md`) in a NEW worktree from the branch's last commit (Hard decision, logged), never in the old one.
- Missing worktree (swept, deleted, or a crash): reconstruct it from the branch, never from memory: a fresh `Agent` with `isolation: "worktree"` whose Start block switches to `<branch head SHA>` on a new `-retry<n>` branch, plus a Restart block built from the run-dir copies.

## Resume

Run this when a session starts `/orchestrator-claude` and may be continuing an interrupted run (crash, compaction, new session).

1. Find the run: scan `~/.orchestrator-claude/runs/<repo-slug>/*/state.json` for `phase != "done"`.
   - With `resume`: take the newest `updated_at`. If none, tell the user (in the language of their message) and stop.
   - Without `resume` (a task is given): take only a run whose `task` matches the request. If none matches, start a new run.
2. Read `state.json`, `<run dir>/roster.json` and the tail of `decisions.md`. Then read each workstream's worktree: `git -C <worktree> log -1`, its report and `ask.md`.
3. Reconcile each workstream:
   - `reports/<name>.md` saved, or a complete report in the worktree: save it and re-run `## Validating a report` (`references/coordinator-checks.md`) if `head_sha` is empty, then mark it `done` or `failed`.
   - Reachable (an agent id from this same session, exit confirmed): resume it with `SendMessage` and the re-entry line.
   - Otherwise: liveness unverifiable, per the lifetime rules above.
   - `pending` with no `handle`: start it normally.
4. Re-ask every `pending_gates` item the user has not answered.
5. Continue from `phase`, and never re-dispatch settled work: a `done` workstream keeps its branch and head, and a `failed` one is retried only through the normal escalation (`references/model-routing.md`, `## Escalation`).
6. Log a `Mechanical` entry "resumed at <phase>" and write `state.json`.
