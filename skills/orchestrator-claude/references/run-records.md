# Run records

## Run directory

`~/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` (this is `{{run_dir}}` in the briefs, `<run dir>` elsewhere). On Windows `~` is `%USERPROFILE%`; use the absolute path everywhere.

- `<repo-slug>`: the repo's top-level directory name, lowercased, non-alphanumerics replaced by `-`.
- `<task-slug>`: 3 to 6 English words from the request (translate a non-English one), same rule; it becomes branch names (`<run>`).
- A directory that already exists gets `-2`, `-3`, ... appended; never reuse one.

Contents: `decisions.md`, `state.json`, `roster.json` (run copy), `briefs/` (everything sent, ASK copies `<name>-ask<n>.md`), `reports/` (saved reports `<name>.md`, archived artifacts), and `docs-drafts/`, `frontier.md`, `clarified-brief.md` (`references/research-and-clarify.md`), `contract-base.txt` (DAG).

Create the directory, `decisions.md`, `state.json` and `<run dir>/roster.json` at step 1 (Start), before any worker, and add a `.orchestrator-claude/` line to `<git common dir>/info/exclude` (writers also do at Finish). Write every run record and brief with your file-writing tool, never with a heredoc or a script fed by one. Workers never write into the run dir.

## decisions.md

One line per entry, appended in time order, in the template under `## Log` in SKILL.md: shell-clock times. Re-read that template after a compaction or resume.

- Mechanical entries are optional; Taste, Hard and Gate entries are required.
- Hard entries name the advisor consult made in the same turn (or the advisor-fallback worker's report) and its view; earlier or conditional advice does not count, except where `## Advisor caps` (`references/coordinator-checks.md`) lets you skip it: log `advisor: n/a`.
- Gate entries record what was asked, when, and the user's answer once it arrives.
- Also log: size class, rejected reports, ChatGPT not consulted and the research route taken, missing or reduced review coverage, accepted risks, stall triggers, launch checks, porcelain differences in the user's checkout, and `finding -> verdict` for each fix you check.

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

- `repo`: canonical absolute path of the user's checkout (`git rev-parse --show-toplevel`); `common_dir`: its absolute `git rev-parse --git-common-dir`. `task`: the request, one line. `user_language`: the request's language, for every message to the user, after a resume too.
- `mechanism`: `agent` or `bash-codex` (a background `codex exec`). `handle`: the agent id or background task id; a convenience, never the only record.
- `base_sha`: the first workstream's start SHA; `base_ref`: each Start block's SHA (full).
- `branch` and `worktree`: from the worker's report, never the notification. `head_sha`: the validated head; empty until then.
- `status`: `asking`, its turn ended with an ASK; `parked`, the whole workstream waits on a gate item or Hard decision (a lead that parked one item stays `running`). `review_waves`: layer-3 waves sent to that lead.
- `reviews`: every non-lead worker (challenger, reviewer, lens, specialist, advisor fallback, ChatGPT delegate) and what it covers; `sha`: the reviewed SHA; `reduced`: a same-vendor fallback ran it; optional `"workstream"` (reviewed) and `"fixed_by"` (the later chained workstream fixing its findings).
- `updated_at`: ISO 8601 with timezone, from the shell clock at write time.

Write after every dispatch and settle: each start, ASK, validated or rejected report, each approval reply, review wave, phase change, gate asked or answered. After layer 0, `phase` returns to `dispatch`. Rewrite the whole file each time.

Gate answers: log the answer and clear the item from `pending_gates`; a mid-run answer keeps `phase`. You run an approved command only for run work (push, PR, merge, a worker's shared-state action); user-owned actions (install scripts, persisted rules or permissions, global config, credentials) go to the user as exact commands. `phase` becomes `done` only after the final report, with nothing pending.

Cleanup, only after the terminal review closed and every worker's exit is confirmed: archive each worktree's declared artifacts (report, `last.md`) into `reports/`, then plain `git worktree remove <path>` for each lead and integrator worktree (and any review worktree left) this run created, never `--force`; branches stay. Ignored run files (`.orchestrator-claude/` in info/exclude) do not block it. A refused (dirty) worktree is kept, logged, and listed in the final report with its contents and remove command (cache-only leftovers listed separately).

## Lifetime rules

- Write each worker's `handle`, `mechanism`, worktree and branch into `state.json` before ending the turn.
- Durable copies in the run dir, never only in worktree files: at every handoff (ASK, report, reviewer exit) copy the ASK text and its context file to `briefs/<name>-ask<n>.md`, every report to `reports/<name>.md`, and the branch and head SHA to `state.json`.
- Agent ids work only within this coordinator session. `SendMessage` a worker only after a confirmed exit: the notification arrived, `TaskStop` succeeded, or `state.json` records it `asking` or `done` with its ASK or report copied into the run dir. Never `SendMessage`, `TaskStop` or poll an untrusted handle (an ended session's, or exit unconfirmed): reconcile it passively, from files and git.
- Liveness unverifiable (exit not confirmed): leave that worktree untouched, never start or resume a second agent in it, log and report it. Recovery is the Restart procedure (`references/model-routing.md`) in a NEW worktree from the branch's last commit (Hard decision, logged).
- A pause is a message, not a process freeze: a lost paused worker is resumed in place once the user lifts the pause, and the resume message states whether the pause still holds.

## Resume

When `/orchestrator-claude` may continue an interrupted run:

1. Find the run: scan `~/.orchestrator-claude/runs/<repo-slug>/*/state.json` for `phase != "done"`, keeping only runs whose `repo` and `common_dir` equal this checkout's.
   - With `resume`: take the newest `updated_at`. None: tell the user, in their language, and stop.
   - Without `resume`: take only a run whose `task` matches the request; none matches, start a new run.
2. Read `state.json`, `<run dir>/roster.json` and the tail of `decisions.md`, then, passively, each worktree's `git -C <worktree> log -1`, report and `ask.md`.
3. Reconcile liveness first, for every unsettled workstream and review (a `done` workstream whose worktree cleanup removed: only `git rev-parse <branch>` matching `head_sha`; a closed review: nothing):
   - Exit confirmed (lifetime rules): a report counts only if it is that attempt's (branch and worktree match `state.json`) and its head SHA equals `git rev-parse <branch>` (reviews: their `sha`). Save it and run `## Validating a report` (`references/coordinator-checks.md`), even when `head_sha` is set; mark it `done` or `failed` (an advisor-fallback entry: then decide its `of`). No report: workstreams, `SendMessage` with the re-entry line and the Restart facts (`references/model-routing.md`) if the agent id is from this session, else Restart in a new worktree; reviews: a fresh one.
   - Exit unconfirmed: liveness unverifiable; never accept its report. A review: a fresh one (an open advisor-fallback entry: a fresh consult, then decide).
   - Worktree gone: its Restart brief in a fresh worker. `pending` with no `handle`: start it normally.
4. Re-ask every `pending_gates` item the user has not answered.
5. Continue from `phase`, and never re-dispatch settled work: a `done` workstream keeps its branch and head; a `failed` one is retried only through `## Escalation` (`references/model-routing.md`).
6. Log a `Mechanical` entry "resumed at <phase>" and write `state.json`.
