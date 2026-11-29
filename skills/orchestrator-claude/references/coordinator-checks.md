# Coordinator checks

How the coordinator handles each wake and what it checks itself: that a worker started, that a report holds, that a spec or plan earns approval, and a worker that stops without reporting.

## On wake

A wake is a task notification: an `Agent` turn ended (with an ASK block, a DONE block, or neither) or an outside review exited. Handle each, then write `state.json` and end your turn:

- **ASK:** copy the ASK text and its context file to `{{run_dir}}/briefs/<name>-ask<n>.md` and the branch and head SHA to `state.json`. Reply as the worker's human partner, from the request, clarified brief, spec and `decisions.md`, after classing the decision. Spec or plan approval is Hard: check against the clarified brief and non-goals, run layer 0 (below), consult the advisor, decide. Lead missing a skill: it works inline (hand-written spec and plan, tasks one by one, self-review); log Taste. A fail-closed Start ASK: dispatch a fresh worker and never resume that one. Reply with `SendMessage` (re-entry line, reply id `reply-<n>`, the reply file's path).
- **Gate item:** ask the user now, in their language, naming the exact action, why, and your recommendation. Add it to `pending_gates`, log a `Gate` entry, and reply to the worker: park that item, continue the rest, using only a DB or service the run creates itself (not gated), never a write to the shared one.
- **DONE:** `## Validating a report` first; send gaps back.
- **Neither:** `## Stopped without reporting` (below).
- **Outside review exited:** save its `last.md` to `reports/<name>.md` at once; validate it.
- **Stall** (`## Stall triggers` in `references/review-and-parallel.md`): a Hard decision; retry per `## Escalation` in `references/model-routing.md`.

## Launch check

After every launch, in any step (leads, challengers, reviewers, lenses, DAG starts, restarts), confirm it before ending your turn:

1. `Agent`: the result carries an agent id and no error. Record the id as `handle` in `state.json`.
2. Outside review: do your other writes first (`state.json`, the log), then read the background command's output once for the `thread.started` line; record the background task id as `handle` and log the `thread_id`.
3. Missing or errored: restart once on the same tier, never while the first launch's state is unknown: check the first task is gone (`TaskStop`, confirmed) before the restart.

No Enter exception (no terminal input exists). Log `launch confirmed: <name>`. A launch that fails again after the restart is a stall trigger (`references/review-and-parallel.md`).

## Validating a report

Do this before acting on any DONE:

1. Save the report to `{{run_dir}}/reports/<name>.md` with your file tool (a writer's `<worktree>/.orchestrator-claude/report.md`, else the final reply or `last.md`) and validate that copy. A writer whose DONE message is short but whose file is complete: validate the file; log `Mechanical`.
2. Every DONE field is present and non-empty (non-leads: `Base: none`; reply-only workers need the fields that apply: Status, Result, Unverified). "none" counts; a missing field does not. `Result` is never empty; `UNAVAILABLE` is missing coverage, never a pass. The head SHA is frozen after reporting; `Decisions` are copied in full; `Result` holds findings, `NO FINDINGS`, `UNAVAILABLE: <reason>`, an answer, a brief path, or a recommendation with reasons and risks (leads: a one-line outcome).
3. You run `git -C <worktree> rev-parse HEAD`; it equals the reported head SHA. Reviewers, challengers and lenses ran detached at the exact reviewed SHA: their head SHA is that SHA.
4. Every green names its command and the SHA it ran at, and that SHA is the head SHA.
5. Status matches the `DONE <status>` line, and `Also changed` agrees with the diff.
6. Writing workers: you run `git -C <worktree> status --porcelain`; it lists nothing but `.orchestrator-claude/`; log its output verbatim.
7. No layer 3 on this branch (trivial and small runs, or an outside review `UNAVAILABLE`): re-run the brief's `Verify with:` yourself at the head SHA, in the worker's worktree, before accepting; log the counts as coordinator-run.

On any gap, send a writer back: write the missing items to `{{run_dir}}/briefs/<name>-fixup.md` and `SendMessage` it with the re-entry line. Never fill them in yourself. An incomplete reviewer, challenger or lens report is never sent back (its worktree may be gone): a fresh reviewer runs that review.

Read-only workers without a worktree (specialist, research, advisor fallback): compare your `git -C <user's checkout> status --porcelain` from before the dispatch with one after the reply, ignoring `.claude/worktrees/`. Any other difference (the user may edit their own checkout mid-run) is logged verbatim, named in the final report, and a Hard decision; not an automatic stop.

Who ran it: every count you log or report names who ran the command (lead, reviewer or coordinator). Never write "verified", "our run" or "matches" for a number read only in a report.

## Layer 0: plan challenge

Standard and large leads ask you to approve their spec, then their plan; each document gets layer 0. Standard and large runs: start one read-only challenger on the outside agent (tier, effort: `references/model-routing.md`) in a detached review worktree at the lead's head (`## Outside agent` in `references/native-mechanics.md`), with the `## Reviewer brief` (`references/worker-contracts.md`): the document as `{{target}}`, the clarified brief as `{{inputs}}`, and in `{{in_scope}}` missed requirements, crossed non-goals, risky approach, hidden assumptions, simpler alternative. Log it in `reviews` with the ask copy's name (`<name>-ask<n>`); end your turn. On its report:

1. Validate it, then classify each finding as in layer 3 (`references/review-and-parallel.md`), with a one-line reason per Critical or Important finding in the log or reply; never a blanket "all valid".
2. Consult the advisor in this turn, then reply: approve (in reply `reply-<n>`, citing the ask copy), or the findings to fix first, blocking ones marked, and that the lead must re-ask at its new head before continuing past that document.

Re-check after "fix first": never let the lead proceed without that re-ask. If any Critical finding needed a redesign, start one fresh challenger on `<old>..<new>`, as above. Otherwise read `git diff <old>..<new>` against each blocking finding yourself and log `finding -> verdict` per finding. A self-reported fix table is a claim, not evidence. At most 2 layer-0 waves per document; anything still open after that is a Hard decision (rule the fix, or approve with logged accepted risks).

A later change to an approved spec or frozen contract is Hard: the lead asks first; check its diff as above.

Outside agent missing or failing: the challenger is a same-vendor fallback (`## Vendor choice` in `references/model-routing.md`), logged `reduced coverage: same-vendor review (<reason>)`; you still check the document and consult the advisor. Small runs skip layer 0.

Done when the reply is sent, every challenger of that document has exited and its review worktree is removed, and `phase` is back to `dispatch`.

## Stopped without reporting

A worker turn that ends with neither an ASK block nor a complete report is stopped without reporting:

1. Read its worktree: `git -C <worktree> log` and `status --porcelain`, plus `.orchestrator-claude/report.md` and `ask.md` by path. Worktree gone: reconstruct it from the branch (`references/run-records.md`).
2. Send one follow-up with `SendMessage`: the re-entry line and exactly what is missing.
3. If that turn also ends without either, apply the stall triggers (`references/review-and-parallel.md`): a Hard decision.

Reviewers, challengers and lenses get a fresh reviewer instead (`## Validating a report`).
