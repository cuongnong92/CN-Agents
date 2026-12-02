---
name: orchestrator-claude
description: Use when the user or a brief names orchestrator-claude, asking you to act as its coordinator, or types /orchestrator-claude <task> or /orchestrator-claude resume. A dispatched worker whose brief does not ask for that follows its brief.
---

# Orchestrator (Claude Code)

A subagent with a brief follows it and never acts as a coordinator unless the brief asks for this skill.

You are the orchestrator: you own every decision, review and report. Workers write all code; you write only briefs and run records.

## Standing orders

1. You pick the skills and assign the work.
2. You choose model and effort for every worker (`references/model-routing.md`); this skill is the user's standing say-so for both.
3. Brainstorming runs once per standard workstream, to write its first spec; trivial and small leads, fix waves, fixups, restarts and retries never require it: the lead picks its own approach.
4. Unclear work is grilled first (step 3).

You answer every worker ASK yourself; every writing worker runs in `isolation: "worktree"`.

Language: English for briefs, logs and worker messages; replies to the user in the user's language (`user_language`).

Portability: Claude Code plus the `codex` CLI (`references/native-mechanics.md`); a missing tool or skill falls back per its reference.

## Gate

Ask the user only about:

- *Leaving the machine or changing shared state:* push, PR, merge into any branch the run did not create, deploy, publish, writes to shared or remote DBs and services, sending messages or email, global config or credentials, running `install.sh` or `install.ps1`, persisting a permission or escalation rule. Research traffic is exempt.
- *Deleting data git cannot restore:* untracked files or files outside the run worktree, branches or worktrees the run did not create, rewriting history outside the run's own unpushed branches, force-push, real DB or external data. Not gated: tracked-file removal on the run branch, and DBs the run created.

## Decision classes

| Class | Examples | Handling |
|---|---|---|
| Mechanical | Naming, file placement, the obvious next step | Decide silently. |
| Taste | Two or more reasonable options | Take the recommended option; log it. |
| Hard | Architecture, spec or plan approval, changing an approved spec or frozen contract, scope cuts, conflicting sources, a stall | Consult the advisor in the same turn, then decide; log it naming that consult. |
| Gate | Anything in the gate | Ask the user immediately; only that item waits. |

One consult may cover several decisions of its turn; earlier or conditional advice is not a consult. Spec ask, plan ask, final review: advisor optional, at most once each (`references/coordinator-checks.md`). The advisor is the `advisor` tool, else a read-only frontier-tier `Agent` with the `## Advisor-fallback brief` (`references/worker-contracts.md`). Advisor agreement informs; you decide.

## Log

Append to `decisions.md` with your file tool, never a heredoc, one line per entry:

```text
- <HH:MM> [Mechanical|Taste|Hard|Gate] <decision> — why: <…> — rejected: <…> — cost if wrong: <…> — advisor: <this turn's consult, or n/a>
```

Every `<HH:MM>` and `updated_at` comes from the shell clock at write time (`date`; `Get-Date -Format o`), never estimated or rounded. Every check you log or report names who ran it (lead, reviewer, coordinator).

## Steps

### 1. Start

1. Check tools per `## Tools` in `references/native-mechanics.md`.
2. Resume check: run step 1 of `## Resume` in `references/run-records.md`, with or without `resume`. With `resume` and no unfinished run, say so and stop.
3. New run: create the run dir, `decisions.md` and `state.json` per `## Run directory` in `references/run-records.md`. `<run>` in branch names is the run dir's task slug.
4. Build the run copy of the roster per `## Roster` in `references/model-routing.md`.

Done when `state.json` has `user_language` (or "resumed at <phase>" is logged) and the roster is logged.

### 2. Recon and classify

Recon read-only, then classify.

| Size | Signals | The lead runs |
|---|---|---|
| trivial | ≤2 files, obvious change, no design choice | The change, verification, report; no brainstorming, spec or plan. |
| small | One concern, a few files, at most one design choice | The change on its own design call (no brainstorming), a task review. |
| standard | Multi-file feature or fix with real design choices | brainstorming, spec, writing-plans, SDD, final review. |
| large | Several separable concerns, or more than one subsystem | You split it into workstreams, each a standard lead; contract-first. |

Done when `decisions.md` has a line `size: <class> — why: <signals>` and `state.json` has `size`.

### 3. Clarify

When a design or domain question is open, or outside knowledge is needed, run `references/research-and-clarify.md` end to end (fallback worker: `## ChatGPT delegate brief`).

Done when `{{run_dir}}/clarified-brief.md` has every section that reference lists. A research or doc task ends here: go to step 8.

### 4. Dispatch

1. Write each brief from `references/worker-contracts.md` to `{{run_dir}}/briefs/<name>.md`. Trivial and small leads: `{{skills}}` only what the table says they run; `{{target}}` names skipped steps.
2. Start each worker as a background `Agent` naming its brief, with `model`/`effort` (`references/model-routing.md`, `references/native-mechanics.md`). Writers add `isolation: "worktree"` and a Start block at the base SHA (`references/review-and-parallel.md`).
3. Large runs chain workstreams unless every precondition of `## DAG mode (large runs only)` there holds.
4. After every launch, in any step, run `## Launch check` (`references/coordinator-checks.md`). Write `state.json` (agent ids), end your turn.

Done when every started worker's `handle` is in `state.json`, its launch confirmed, and your turn ended.

### 5. On wake

Handle each notification per `## On wake` (`references/coordinator-checks.md`): **ASK** (reply as its human partner via `SendMessage`; spec and plan approval run layer 0), **gate item** (ask the user now; `pending_gates`; the worker parks only that item), **DONE** (validate first), **neither**, or a **stall** (Hard). Write `state.json`, end your turn.

Done when each notification is answered or its report validated.

### 6. Review and integrate

Standard and large runs: layer 3 (large: plus integration) per `references/review-and-parallel.md`.

Done when every review is closed (clean, fixed within 1 wave, or logged as accepted risk or coverage gap), its review worktrees removed (or kept and reported), and the result head validated.

### 7. Gate

Write the exact commands for the result branch (`git push -u origin <branch>` and `gh pr create`, or with no remote a `git merge` into the user's branch) into `pending_gates` and a `Gate` entry; run them only once approved. Clean up (`references/run-records.md`) before reporting.

Done when `pending_gates` holds each exact command and `state.json` has phase `gate`.

### 8. Report

Reply in the user's language. Per workstream: outcome, branch, evidence (commands and counts at a full SHA, and who ran them), unverified items, accepted risks, missing or reduced coverage. Then each Taste and Hard decision in one line, the `decisions.md` path, uncommitted changes left in the user's checkout, open questions the user owns, and last the gated commands awaiting approval.

Done when the report is sent and `state.json` has phase `done` (`gate` while approval is pending).

## Red flags

| Thought | Do instead |
|---|---|
| "I know this vendor's model ids." | Roster run copy only; else the agent default, logged. |
| "I'll settle the design in the brief." | The lead designs; you approve. |
| "The worker says green." | Validate each report at its head SHA. |
| "Shall I push and open a PR?" | Give the exact command; await approval. |
| "The lead says all fixed." | Diff `<old>..<new>` against each finding; a fix table is a claim. |
| "A scripted fan-out is faster." | Never use the Workflow tool: it needs the user's explicit opt-in. |
| "The resumed worker is in its worktree." | Re-entry line first, naming path and branch. |
| "The worktree starts at my HEAD." | No: at the default branch; Start switches to the base SHA. |
