# Run records

What the orchestrator writes for every run, and how a new session resumes one. `ORCA` is the Orca CLI your session resolved.

## Run directory

`~/.orchestrator-orca/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` (this is `{{run_dir}}` in the briefs). On Windows `~` is `%USERPROFILE%`; use the absolute path everywhere.

- `<repo-slug>`: the repo's top-level directory name, lowercased, non-alphanumerics replaced by `-`.
- `<task-slug>`: 3 to 6 English words from the request (translate a non-English one), same rule; it becomes branch names.

Contents:

| Path | Holds |
|---|---|
| `decisions.md` | The decision log (format below). |
| `state.json` | Run state for resume (schema below). |
| `briefs/` | Every worker brief, fix-up and review-wave message, as sent. |
| `reports/` | The saved `worker_done` mail body per worker (`<name>.md`). |
| `docs-drafts/` | Glossary and ADR drafts (`references/research-and-clarify.md`, `## 6. Docs drafts`). |
| `frontier.md` | Every self-grill frontier round, with each question's route (`references/research-and-clarify.md`). |
| `clarified-brief.md` | The research and clarify outcome. |

Create the directory, `decisions.md` and `state.json` at step 1 (Start), before any dispatch. In the same step, for every run of every size, run `ORCA orchestration run-create --environment local --objective "<task>"` and put its id in `run_id`. Every later `worker-start`, `task-create`, `task-list` and `worker-list` passes `--environment local --run <run_id>`. Write every run record and brief (`decisions.md`, `state.json`, briefs, saved reports) with your file-writing tool, never with a heredoc or a script fed by one.

## decisions.md

One line per entry, appended in time order, in the template under `## Log` in SKILL.md: shell-clock times, written with your file tool (rewrite or Edit). Re-read that template after a compaction or resume.

- Mechanical entries are optional; Taste, Hard and Gate entries are required.
- Hard entries name the advisor consult made in the same turn (or the advisor-fallback worker's report) and its view; earlier or conditional advice does not count, except where `## Advisor caps` (`references/coordinator-checks.md`) lets you skip it: log `advisor: n/a`.
- Gate entries record what was asked, when, and the user's answer once it arrives.
- Also log: size class, rejected reports, ChatGPT not consulted and the research route taken, missing review coverage, accepted risks, stall triggers, launch checks, and `finding -> verdict` for each fix you check.

## state.json

```json
{"run_id": "", "repo": "", "task": "", "user_language": "", "phase": "recon|clarify|dispatch|review|integrate|gate|done",
 "size": "trivial|small|standard|large|research", "base_sha": "",
 "workstreams": [{"name": "", "task_id": "", "dispatch_id": "", "agent": "", "model": "",
   "branch": "", "worktree": "", "head_sha": "", "status": "pending|running|done|failed|parked",
   "review_waves": 0}],
 "reviews": [{"name": "", "task_id": "", "dispatch_id": "", "of": "", "status": "running|done|unavailable",
   "workstream": "", "fixed_by": ""}],
 "pending_gates": [{"item": "", "asked_at": ""}], "updated_at": ""}
```

Field notes:

- `run_id`: the Orca run id from the step-1 (Start) `run-create`. `repo`: absolute path of the user's checkout. `task`: the user's request, one line. `user_language`: the language of that request (e.g. `en`, `vi`, `ja`); every message to the user uses it, after a resume too.
- `task_id`: from the `worker-start` receipt, or `task-create`.
- `base_sha`: full SHA the first workstream started from.
- `head_sha`: the validated head from the worker's report; empty until then.
- `status`: `parked` means the whole workstream waits on a gate item or a Hard decision; a lead that parked one item and keeps working stays `running` (the item is in `pending_gates`).
- `review_waves`: layer-3 waves sent to that lead (at most 2; `references/review-and-parallel.md`).
- `reviews`: every non-lead worker (reviewer, lens, advisor fallback, ChatGPT delegate) and what it covers, so a resume can reconcile it. Optional `workstream`: the workstream it reviews; `fixed_by`: the workstream whose lead fixes its findings, when that is a later chained one.
- `updated_at`: ISO 8601 with timezone, from the shell clock at write time (`date`; `Get-Date -Format o`), never estimated.

Write after every dispatch and settle: each `worker-start`, each validated or rejected report, each approval reply, each review wave, each phase change, each gate asked or answered. After layer 0, `phase` returns to `dispatch`. Rewrite the whole file each time, and set `updated_at`. A follow-up `send` to a finished worker: record the new `dispatch_id` and `task_id` from the send receipt.

After the user approves a gate item: run the command, record the answer in `decisions.md`, clear the item from `pending_gates`, and set `phase` to `done` when none remain.

## Resume

Run this when a session starts `/orchestrator-orca` and may be continuing an interrupted run (crash, compaction, new session).

1. Find the run: scan `~/.orchestrator-orca/runs/<repo-slug>/*/state.json`, and the older `~/.claude/orchestrator-orca/runs/<repo-slug>/*/state.json`, for `phase != "done"`.
   - With `resume`: take the newest `updated_at`. If none, tell the user (in the language of their message) and stop.
   - Without `resume` (a task is given): take only a run whose `task` matches the request. If none matches, start a new run.
2. Read `state.json` and the tail of `decisions.md`. Then check each workstream that has a `dispatch_id`: `ORCA orchestration worker-list --environment local --run <run_id>` for the set, or `ORCA orchestration worker-show --dispatch <dispatch_id>` for one.
3. Reconcile each workstream:
   - Orca says settled and `reports/<name>.md` exists: re-run `## Validating a report` (`references/coordinator-checks.md`) if `head_sha` is empty, then mark it `done` or `failed`.
   - Orca says settled but no saved report: read the worker's mail or report file, save it, validate it.
   - Still running: leave it; wait for its mail.
   - Stop reason `lost`, old process confirmed gone (`worker-show` confirms exit, or an Orca restart closed its terminal and none of the worker's agent processes survive): reopen it in place first with `send --to dispatch:<old dispatch_id>`, per `## Escalation` in `references/model-routing.md`; record the receipt's new ids. A pause is a message, not a process freeze: a paused worker is still lost if Orca restarts, and this reopen applies to it once the user lifts the pause (its reopen message states whether the pause still holds).
   - Liveness `unverifiable` (exit not confirmed): no `send`, no second agent. Follow `ORCA skills get orchestration --reference references/worker-teardown.md`; if it stays unverifiable, record a Hard decision and report the uncertainty.
   - `pending` with no `dispatch_id`: dispatch it normally.
4. Re-ask every `pending_gates` item the user has not answered.
5. Continue from `phase`, and never re-dispatch settled work: a `done` workstream keeps its branch and head, and a `failed` one is retried only through the normal escalation (`references/model-routing.md`, `## Escalation`) with `--retry-of`.
6. Log a `Mechanical` entry "resumed at <phase>" and write `state.json`.
