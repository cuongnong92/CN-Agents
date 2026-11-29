# Coordinator checks

What the coordinator checks itself on each wake.

## On wake

Each wake is a task notification (an `Agent` turn ended, or an outside review exited). Handle each, write `state.json`, end your turn:

- **ASK:** make the durable copies (`## Lifetime rules` in `references/run-records.md`). Reply as the worker's human partner, from the request, clarified brief, spec and `decisions.md`, after classing the decision. Spec approval and plan approval are Hard: check against the clarified brief and non-goals, run layer 0 (below); advisor per `## Advisor caps`; decide. Lead missing a skill: it works inline (hand-written spec and plan, tasks one by one, self-review); log Taste. A fail-closed Start ASK: dispatch a fresh worker and never resume that one. Reply per `## Follow-up and stop` (`references/native-mechanics.md`).
- **Gate item:** ask the user now, in their language, naming the exact action, why, and your recommendation. Add it to `pending_gates`, log a `Gate` entry, and reply to the worker: park that item, continue the rest, using only a DB or service the run creates itself (not gated), never a write to the shared one.
- **DONE** (or an outside review's exit, its `last.md` saved at once): `## Validating a report` first; send gaps back.
- **Neither:** `## Stopped without reporting`.
- **Stall** (`## Stall triggers` in `references/review-and-parallel.md`): Hard; retry per `## Escalation` in `references/model-routing.md`.

## Launch check

Confirm every launch (leads, challengers, reviewers, lenses, DAG starts, restarts) before ending your turn:

1. `Agent`: the result carries an agent id and no error. Record the id as `handle` in `state.json`.
2. Outside review: after your other writes (`state.json`, the log), read the background output once for `thread.started`; `handle` is the background task id; log the `thread_id`.
3. Missing or errored: restart once on the same tier, only after the first task is confirmed gone (`TaskStop`).

Log `launch confirmed: <name>`. A launch that fails again after the restart is a stall trigger (`references/review-and-parallel.md`).

## Validating a report

Do this before acting on any DONE:

1. Save the report to `{{run_dir}}/reports/<name>.md` with your file tool (a writer's `<worktree>/.orchestrator-claude/report.md`, else the final reply or `last.md`) and validate that copy. A short DONE message with a complete file: validate the file; log `Mechanical`.
2. Every DONE field is present and non-empty (non-leads: `Base: none`; reply-only workers need the fields that apply: Status, Result, Unverified). "none" counts; a missing field does not. `Result` is never empty; `UNAVAILABLE` is missing coverage, never a pass. `Result` holds findings, `NO FINDINGS`, `UNAVAILABLE: <reason>`, an answer, a brief path, or a recommendation with reasons and risks (leads: a one-line outcome); the head SHA is frozen after reporting; `Decisions` are copied in full.
3. You run `git -C <worktree> rev-parse HEAD`; it equals the reported head SHA. Reviewers, challengers and lenses ran detached at the exact reviewed SHA: their head SHA is that SHA.
4. Every green names its command and the SHA it ran at, and that SHA is the head SHA.
5. Status matches the `DONE <status>` line, and `Also changed` agrees with the diff.
6. Writing workers: you run `git -C <worktree> status --porcelain`; it lists nothing but `.orchestrator-claude/`; log its output verbatim.
7. No layer 3 on this branch (trivial and small runs, or an outside review `UNAVAILABLE`): re-run the brief's `Verify with:` yourself at the head SHA, in the worker's worktree, before accepting; log the counts as coordinator-run.

On any gap, send a writer back: write the missing items to `{{run_dir}}/briefs/<name>-fixup.md` and `SendMessage` it with the re-entry line. Never fill them in yourself. An incomplete reviewer, challenger or lens report is never sent back (its worktree may be gone): a fresh reviewer runs that review.

Read-only workers: also the user-checkout porcelain comparison (`references/native-mechanics.md`).

Who ran it: every count you log or report names who ran the command. Never write "verified", "our run" or "matches" for a number read only in a report.

## Layer 0: plan challenge

Standard and large leads ask twice: the spec before writing-plans, then the plan before SDD.

Spec ask: check the spec yourself against the clarified brief and non-goals (no challenger), then reply as in step 2 below.

Plan ask: the one cross-review, of spec and plan together. Start one read-only challenger on the outside agent (tier, effort: `references/model-routing.md`) at the lead's head (`## Outside agent` in `references/native-mechanics.md`), with the `## Reviewer brief` (`references/worker-contracts.md`): the spec and plan as `{{target}}`, the clarified brief as `{{inputs}}`, and in `{{in_scope}}` missed requirements, crossed non-goals, risky approach, hidden assumptions, simpler alternative, spec-plan mismatches. Log it in `reviews`; end your turn. On its report:

1. Validate it, then classify each finding as in layer 3 (`references/review-and-parallel.md`), with a one-line reason per Critical or Important finding in the log or reply; never a blanket "all valid".
2. If you want a second view, consult the advisor in this turn (`## Advisor caps`). Then reply: approve (in reply `reply-<n>`, citing the ask copy), or the findings to fix first (in the plan ask, spec or plan), blocking ones marked, and that the lead must re-ask at its new head before continuing. Spec fixes the plan ask requests belong to that ask, not to a later spec change.

Re-check after "fix first": never let the lead proceed without that re-ask. You decide it alone, with no advisor and no new challenger, even after a redesign: read `git diff <old>..<new>` against each blocking finding, log `finding -> verdict` per finding, and log the approval as Hard with `advisor:` naming that ask's consult, or n/a. A self-reported fix table is a claim, not evidence. At most 2 fix rounds per ask; anything still open after that you rule yourself: name the fix, or approve with logged accepted risks.

A later change to an approved spec or frozen contract is Hard: the lead asks first; check its diff as above.

Outside agent missing or failing: a same-vendor fallback challenger (`## Vendor choice` in `references/model-routing.md`), logged `reduced coverage: same-vendor review (<reason>)`; you still check both documents. Small runs skip layer 0.

Done when the reply is sent, the challenger's review worktree removed, and `phase` back to `dispatch`.

## Advisor caps

The advisor is optional at three points; consult only when you judge a second view worth it, at most once each:

- the spec ask;
- the plan ask, after its challenger reports;
- the final review (layer 3 with its fix waves and lenses), and only for a Critical finding.

Re-asks after "fix first" and fix waves get no consult. These caps override the Hard rule's same-turn consult for those decisions; log `advisor: n/a` when you skip it. Other Hard decisions (a later change to an approved spec or frozen contract, scope cuts, stalls) keep their consult.

## Stopped without reporting

A worker turn ending with neither an ASK block nor a complete report:

1. Read its worktree: `git -C <worktree> log` and `status --porcelain`, plus `.orchestrator-claude/report.md` and `ask.md` by path. Worktree gone: reconstruct it from the branch (`references/run-records.md`).
2. Send one follow-up with `SendMessage`: the re-entry line and exactly what is missing.
3. If that turn also ends without either, apply the stall triggers (`references/review-and-parallel.md`): a Hard decision.

Reviewers, challengers and lenses get a fresh reviewer instead (`## Validating a report`).
