# Coordinator checks

How the coordinator handles each wake and what it checks itself: that a worker started, that a report holds, that a spec or plan earns approval, and how to answer after Orca's fallback. `ORCA` is the Orca CLI your session resolved.

## On wake

Handle each message, then write `state.json` and end your turn:

- **`ask`:** reply as the worker's human partner, from the request, clarified brief, spec and `decisions.md`, after classing the decision. Spec approval and plan approval are Hard: check against the clarified brief and non-goals, run layer 0 (below); advisor per `## Advisor caps`; decide. Orca may have told the worker you stopped: see `## Coordinator-stopped fallback`. Lead missing a skill: have it work inline (hand-written spec and plan, tasks one by one, self-review); log Taste.
- **Gate item:** ask the user now, in their language, naming the exact action, why, and your recommendation. Add it to `pending_gates`, log a `Gate` entry, and reply to the worker: park that item, continue the rest, using only a DB or service the run creates itself (not gated), never a write to the shared one.
- **`worker_done`:** `## Validating a report` (below) first; send gaps back.
- **Stall** (`## Stall triggers` in `references/review-and-parallel.md`): a Hard decision; retry per `## Escalation` in `references/model-routing.md`.

## Launch check

After every `worker-start`, in any step (leads, challengers, reviewers, lenses, DAG starts, restarts), confirm the worker took its brief before ending your turn:

1. Do your other writes first (`state.json`, the log), so about a minute passes. Then read once: `ORCA orchestration worker-read --dispatch <dispatch_id> --source terminal`.
2. Stage `input_accepted` alone is no proof either way; the terminal tail shows whether the agent is working.
3. Brief still sitting unsubmitted in the input: send Enter once, `ORCA terminal send --terminal <handle> --enter` (the worker's terminal handle, from `worker-show --json`), log it `Mechanical`, and read again. This single Enter is the one sanctioned exception to never typing into another agent's input; everything else goes through `orchestration send`.
4. Still idle: restart once on the same tier (`## Escalation` in `references/model-routing.md`).

Log `launch confirmed: <name>`. A worker still idle after the Enter and the restart is a stall trigger (`references/review-and-parallel.md`).

## Validating a report

Do this before acting on any `worker_done`:

1. Save the mail body to `{{run_dir}}/reports/<name>.md` with your file-writing tool, or copy `<worktree>/.orchestrator-orca/report.md` there; validate that copy. If the `worker_done` send failed (Orca reports the worker stopped without reporting) but the report file is complete, validate the file, then accept it or have the worker resend; log `Mechanical`.
2. Every Finish field is present and non-empty (non-leads: `Base: none`). "none" counts; a missing field does not. `Result` is never empty; `UNAVAILABLE` is missing coverage, never a pass.
3. `git -C <worktree> rev-parse HEAD` equals the reported head SHA.
4. Every green names its command and the SHA it ran at, and that SHA is the head SHA.
5. Status matches the `--outcome`, and `Also changed` agrees with the diff.
6. Writing workers: `git -C <worktree> status --porcelain` lists nothing but `.orchestrator-orca/`; log its output verbatim.
7. No layer 3 on this branch (trivial and small runs, or an outside review skipped or `UNAVAILABLE`): re-run the brief's `Verify with:` yourself at the head SHA, in the worker's worktree, before accepting; log the counts as coordinator-run.

On any gap, send the worker back and list the missing items. Never fill them in yourself.

```text
ORCA orchestration send --to dispatch:<dispatch_id> --subject "Report incomplete" --body-file {{run_dir}}/briefs/<name>-fixup.md
```

Who ran it: every count you log or report names who ran the command (lead, reviewer or coordinator). Never write "verified", "our run" or "matches" for a number you only read in a report.

## Layer 0: plan challenge

Standard and large leads ask twice: the spec before writing-plans, then the plan before SDD.

Spec ask: check the spec yourself against the clarified brief and non-goals (no challenger yet), then reply as in step 2 below.

Plan ask: the one cross-review, of spec and plan together. Start one read-only challenger (agent, tier, effort: `references/model-routing.md`) in its own `new-child` worktree on the lead's head, with the `## Reviewer brief` (`references/worker-contracts.md`): the spec and plan as `{{target}}`, the clarified brief as `{{inputs}}`, and in `{{in_scope}}` missed requirements, crossed non-goals, risky approach, hidden assumptions, simpler alternative, spec-plan mismatches. Log it in `reviews` with the ask's message id; end your turn. On its report:

1. Validate it, then classify each finding as in layer 3 (`references/review-and-parallel.md`), with a one-line reason per Critical or Important finding in the log or reply; never a blanket "all valid".
2. If you want a second view, consult the advisor in this turn (`## Advisor caps`). Then reply: approve (citing the ask's message id), or the findings to fix first (in the plan ask, spec or plan), blocking ones marked, and that the lead must re-ask at its new head before continuing. Spec fixes the plan ask requests belong to that ask, not to a later spec change.

Re-check after "fix first": never let the lead proceed without that re-ask. You decide it alone, with no advisor and no new challenger, even after a redesign: read `git diff <old>..<new>` against each blocking finding and log `finding -> verdict` per finding, and the approval as Hard with `advisor:` naming that ask's consult, or n/a. A self-reported fix table is a claim, not evidence. At most 2 fix rounds per ask; anything still open after that you rule yourself: name the fix, or approve with logged accepted risks.

A later change to an approved spec or frozen contract is Hard: the lead asks first; check its diff as above.

No outside agent (`## Vendor choice` in `references/model-routing.md`): skip the challenger, logged; you still check both documents. Small runs skip layer 0.

Done when the reply is sent, the challenger is released (`worker-release`; never rely on Orca's auto-release), and `phase` is back to `dispatch`.

## Advisor caps

The advisor is optional at three points; consult only when you judge a second view worth it, at most once each:

- the spec ask;
- the plan ask, after its challenger reports;
- the final review (layer 3 with its fix waves and lenses), and only for a Critical finding.

Re-asks after "fix first" and fix waves get no consult. These caps override the Hard rule's same-turn consult for those decisions; log `advisor: n/a` when you skip it. Other Hard decisions (a later change to an approved spec or frozen contract, scope cuts, stalls) keep their consult.

## Coordinator-stopped fallback

Orca may tell a waiting worker that its coordinator stopped and it should decide itself, even seconds into your handling of its `ask`. The lead brief limits that fallback to Mechanical and Taste items. On wake, answer every pending `ask` regardless. If the worker's messages or terminal show it was told to decide by that fallback, open your reply with "This ruling overrides any decision you made on Orca's coordinator-stopped fallback", and log it.
