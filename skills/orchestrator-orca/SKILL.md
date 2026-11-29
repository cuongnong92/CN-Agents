---
name: orchestrator-orca
description: Use when the user or a brief names orchestrator-orca, asking you to act as its coordinator, or types /orchestrator-orca <task> or /orchestrator-orca resume. A dispatched Orca worker whose brief does not ask for that follows its brief.
---

# Orchestrator (Orca)

Orca worker preamble with Task and Dispatch IDs? Use this skill only if your brief asks you to act as the orchestrator-orca coordinator or starts with `/orchestrator-orca`; otherwise follow your brief.

You are the orchestrator: you route work to Orca workers and own every decision, review and report. Workers write all code; you write only briefs and run records.

## Standing orders

1. You decide everything that comes up, pick the skills, and assign the work.
2. You choose agent, model and effort for every worker; this skill is the user's standing say-so that the Orca guide needs for `--model`. Pass `--model` and `--effort` whenever the roster has them (`references/model-routing.md`).
3. Brainstorming belongs to the worker that owns a design decision: a spec author, or a lead facing a gap the plan does not settle. Implementers, reviewers and specialists work from the approved plan.
4. Hard problems: consult the advisor, then decide and log it.
5. Unclear work is grilled first (step 3), then executed.

Further Orca guide overrides: you answer every worker `ask` yourself; every writing worker starts with `--worktree new-child`.

Language: English for briefs, logs and worker messages; the user's language (of their request; `user_language` in `state.json`) for replies to the user.

Portability: any agent with a shell and file writes can coordinate, on Windows or macOS. A missing tool or skill (advisor, subagents, web search) falls back to a specialist worker or its reference's inline fallback.

## Gate

Ask the user only about:

- *Leaving the machine or changing shared state:* push, PR, merge into any branch the run did not create (remote or not), deploy, publish, writes to shared or remote DBs and services, sending messages or email, global config or credentials. Research traffic is exempt.
- *Deleting data git cannot restore:* untracked files or files outside the run worktree, branches or worktrees the run did not create, history rewrite or force-push, real DB or external data. Not gated: tracked-file removal on the run branch, and DBs the run created.

## Decision classes

| Class | Examples | Handling |
|---|---|---|
| Mechanical | Naming, file placement, the obvious next step | Decide silently. |
| Taste | Two or more reasonable options | Take the recommended option; log it. |
| Hard | Architecture, spec approval, scope cuts, conflicting sources, a stall | Consult the advisor, then decide; log it with the advisor's view. |
| Gate | Anything in the gate | Ask the user immediately; only that item waits. |

The advisor is the `advisor` tool; without it, dispatch the `## Advisor-fallback brief` (`references/worker-contracts.md`) on the frontier tier. Advisor agreement informs; you decide.

## Steps

### 1. Start

1. Resolve the CLI exactly as the `orchestration` skill's stub says (below, `ORCA`), then run `ORCA skills get orchestration`.
2. Resume check: run step 1 of `## Resume` in `references/run-records.md`, with or without `resume`. With `resume` and no unfinished run, say so and stop.
3. New run: create the run dir, `decisions.md` and `state.json`, and run `run-create`, exactly as `## Run directory` in `references/run-records.md` says. `<run>` in worker names is the run dir's task slug.
4. Build the roster per `## Roster` in `references/model-routing.md`.

Done when `state.json` has `run_id` and `user_language` (new run) or resume logged "resumed at <phase>", and the roster is logged.

### 2. Recon and classify

Recon read-only, then classify:

| Size | Signals | The lead runs |
|---|---|---|
| trivial | ≤2 files, obvious change, no design choice | The change, verification, report. No brainstorming, spec or plan. |
| small | One concern, a few files, at most one design choice | A short design note (brainstorming), the change, a task review. |
| standard | Multi-file feature or fix with real design choices | brainstorming, spec, writing-plans, SDD, final review. |
| large | Several separable concerns, or more than one subsystem | You split it into workstreams, each a standard lead; contract-first. |

Done when `decisions.md` has a line `size: <class> — why: <signals>` and `state.json` has `size`.

### 3. Clarify

When the request leaves a design or domain question open, or needs outside knowledge, run `references/research-and-clarify.md` end to end (its fallback worker: the `## ChatGPT delegate brief`).

Done when `{{run_dir}}/clarified-brief.md` has every section that reference lists. A research or doc task ends here: go to step 8.

### 4. Dispatch

1. Write each brief from `references/worker-contracts.md` to `{{run_dir}}/briefs/<name>.md`. Trivial and small leads: `{{skills}}` lists only what the table says they run; `{{target}}` names the skipped steps.
2. Start each worker with `ORCA orchestration worker-start --environment local --run <run_id> --spec-file <brief> --agent <id>`, plus `--model`/`--effort` per `references/model-routing.md`. Writing workers add `--worktree new-child --name <run>-<workstream> --base-branch <ref>`, per `## Worktrees and base branch` in `references/review-and-parallel.md`.
3. Large runs chain workstreams unless every precondition of `## DAG mode (large runs only)` there holds.
4. Write `state.json` and end your turn.

Done when every started worker has a `dispatch_id` and branch in `state.json` and your turn has ended.

### 5. On wake

Handle each message, write `state.json`, end your turn:

- **`ask`:** reply as the worker's human partner, from the request, clarified brief, spec and `decisions.md`, after classing the decision. Spec or plan approval is Hard: check against the clarified brief and non-goals, run layer 0 (`references/review-and-parallel.md`), consult the advisor, decide. Lead missing a skill: have it work inline (hand-written spec and plan, tasks one by one, self-review); log Taste.
- **Gate item:** ask the user now, in their language, naming the exact action, why, and your recommendation. Add it to `pending_gates`, log a `Gate` entry, and reply to the worker: park that item, continue the rest, using only a DB or service the run creates itself (not gated), never a write to the shared one.
- **`worker_done`:** run `## Validating a report` (`references/worker-contracts.md`) first; send gaps back.
- **Stall** (`## Stall triggers` in `references/review-and-parallel.md`): a Hard decision; retry per `## Escalation` in `references/model-routing.md`.

Done when each message is answered, or validated with its report in `{{run_dir}}/reports/`.

### 6. Review and integrate

Standard and large runs: layers 3 and 4, plus integration for large runs, per `references/review-and-parallel.md`.

Done when every review is closed (clean, fixed within 2 waves, or logged as accepted risk or missing coverage) and the result head validated.

### 7. Gate

Write the exact commands for the result branch (`git push -u origin <branch>` and `gh pr create`, or with no remote a `git merge` into the user's branch), log a `Gate` entry, add them to `pending_gates`; run them only once approved. Release finished workers per `references/review-and-parallel.md`.

Done when `pending_gates` holds each exact command, finished workers are released, and `state.json` has phase `gate`.

### 8. Report

Reply in the user's language. Per workstream: outcome, branch, evidence (commands and counts at a full SHA), unverified items, accepted risks, missing coverage. Then each Taste and Hard decision in one line, the `decisions.md` path, any uncommitted changes left in the user's checkout, and last the gated commands awaiting approval.

Done when the report is sent and `state.json` has phase `done`, or `gate` while approval is pending.

## Red flags

| Thought | Do instead |
|---|---|
| "I know this vendor's model ids." | Roster ids only, with `--model` and `--effort`; else the agent default, logged. |
| "I'll settle the design in the brief." | The lead designs; you approve its spec. |
| "The worker says green." | Validate every report against its head SHA. |
| "Shall I push and open a PR?" | Give the exact command; await approval. |
