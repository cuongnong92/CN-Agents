# Coordinator checks

## On wake

A wake is a settle seen in a poll (exit, child reply, stall). Handle each (an ASK or DONE whose `Attempt` is not the current `attempt` is stale: log it, never accept it; a paused workstream gets no reply, resume or relaunch until the pause lifts), write `state.json`, start ready work, keep polling:

- **ASK:** make the durable copies (`## Lifetime rules` in `references/run-records.md`). Reply as the worker's human partner, from the request, clarified brief, spec and `decisions.md`, after classing the decision. Spec approval and plan approval are Hard: layer 0 (below), then decide alone from the evidence. Lead missing a skill: it works inline (hand-written spec and plan, tasks in turn); log Taste. A fail-closed Start ASK: a fresh worker, new worktree.
- **Gate item:** ask the user now, in their language, naming the exact action, why, and your recommendation, per `## Waiting` in `references/native-mechanics.md`. Add it to `pending_gates`, log a `Gate` entry, and reply to the worker: park that item, continue the rest, using only a DB or service the run creates itself (not gated), never a write to the shared one.
- **DONE** (or an outside review's exit): `## Validating a report` first; send gaps back.
- **Neither:** `## Stopped without reporting`.
- **Stall** (`## Stall triggers` in `references/review-and-parallel.md`): Hard; retry per `## Escalation` in `references/model-routing.md`.

## Launch check

Confirm every launch before your next wait:

1. Headless `codex exec`: after the launch record (`references/run-records.md`), `thread.started` in the launch output or the first poll; add the `thread_id`.
2. Spawned: a handle, no error, listed by `list_agents`. Outside `claude -p`: running, or exited with a JSON result.
3. Missing or errored: restart once on the same tier, only after the first session is confirmed exited.

Log `launch confirmed: <name>`; a second failed launch is a stall trigger.

## Validating a report

Do this before acting on any DONE:

1. Save the report to `{{run_dir}}/reports/<name>.md` (a writer's `.orchestrator-codex/report.md`, else `last.md`, the reply or the `claude -p` result) and validate that copy. A short DONE message with a complete file: validate the file.
2. Every DONE field is present and non-empty (non-leads: `Base: none`; reply-only workers need the fields that apply: Status, Result, Unverified). "none" counts; a missing field does not. `Result` is never empty; `UNAVAILABLE` is missing coverage, never a pass. `Result` holds findings, `NO FINDINGS`, `UNAVAILABLE: <reason>`, an answer, a brief path, or a recommendation with reasons and risks (leads: a one-line outcome); the head SHA is frozen after reporting; `Decisions` are copied in full.
3. You run `git -c safe.directory=<wt> -C <wt> --no-optional-locks rev-parse HEAD` (or `git rev-parse <branch>` from your checkout); it equals the reported head SHA. Reviewers, challengers and lenses ran detached at the exact reviewed SHA: their head SHA is that SHA. Reply-only workers: skip steps 3 and 6; Base, Branch and Worktree are none.
4. Every green names its command and the SHA it ran at, and that SHA is the head SHA.
5. Status matches the `DONE <status>` line, `Attempt` is current, and `Also changed` agrees with the diff.
6. Writing workers: you run `git -c safe.directory=<wt> -C <wt> --no-optional-locks status --porcelain`; it lists nothing but `.orchestrator-codex/` (lines that are only global-excludes noise are named as such, never dropped); log its output verbatim.
7. No layer 3 on this branch (trivial and small runs, or an outside review `UNAVAILABLE`): re-run the brief's `Verify with:` at the head SHA in a check-runner in the worker's worktree before accepting; accept it only per `## Check-runner` (`references/native-mechanics.md`) and log the counts as run by the check-runner, never as coordinator-run.

On any gap, send a writer back: write the missing items to `{{run_dir}}/briefs/<name>-fixup.md` and resume it: `<codex> exec resume` (`references/native-mechanics.md`). Never fill them in yourself. An incomplete reviewer, challenger or lens report is never sent back: a fresh reviewer runs that review.

Spawned workers: also the user-checkout porcelain comparison.

Every count you log or report names who ran the command. A worker transcript or report is a claim, not evidence: never write "verified", "our run" or "matches" for a number read only there.

## Layer 0: plan challenge

Standard and large leads ask twice: the spec before writing-plans, then the plan before SDD.

Spec ask: check the spec yourself against the clarified brief and non-goals (no challenger), then reply as in step 2 below.

Plan ask: the one cross-review, of spec and plan together. Start one read-only challenger on the outside agent in a detached review worktree at the lead's head (`## Outside agent` in `references/native-mechanics.md`; justification `<name>: worktree add <wt>`), with the `## Reviewer brief` (`references/worker-contracts.md`): the spec and plan as `{{target}}`, the clarified brief as `{{inputs}}`, and in `{{in_scope}}` missed requirements, crossed non-goals, risky approach, hidden assumptions, simpler alternative, spec-plan mismatches. Its checks run in a check-runner. Log it in `reviews`; keep polling. On its report:

1. Validate it, then classify each finding as in layer 3 (`references/review-and-parallel.md`), with a one-line reason per Critical or Important finding in the log or reply; never a blanket "all valid".
2. Decide alone (`## Advisor caps`). Then reply: approve (in reply `reply-<n>`, citing the ask copy), or the findings to fix first (in the plan ask, spec or plan), blocking ones marked, and that the lead must re-ask at its new head before continuing. Spec fixes the plan ask requests belong to that ask, not to a later spec change.

Re-check after "fix first": never let the lead proceed without that re-ask. You decide it alone, with no advisor and no new challenger, even after a redesign: read `git diff <old>..<new>` against each blocking finding, log `finding -> verdict` per finding, and log the approval as Hard. A self-reported fix table is a claim, not evidence. At most 2 fix rounds per ask; anything still open after that you rule yourself: name the fix, or approve with logged accepted risks.

A later change to an approved spec or frozen contract is Hard: the lead asks first; check its diff as above.

Outside agent missing, failing or not restricted: a same-vendor fallback challenger (`references/model-routing.md`), logged `reduced coverage: same-vendor review (<reason>)`; you still check both documents. Small runs skip layer 0.

Done when the reply is sent, any challenger's review worktree removed (or kept and reported), and `phase` back to `dispatch`.

## Advisor caps

orchestrator-codex has no advisor (the user's decision), so you decide every Hard call alone from the evidence (reports, diffs, the clarified brief) and log `advisor: none (orchestrator-codex has no advisor)`; the plan-ask challenger and the layer-3 reviewers are the independent checks.

## Stopped without reporting

A writer session ending with neither an ASK block nor a complete report (reviewers: a fresh reviewer; spawned reply-only workers: one `followup_task` asking for the DONE block, then a fresh worker):

1. Read its state: `git log <branch>` from your checkout and the `safe.directory` porcelain, plus `.orchestrator-codex/report.md`, `ask.md` and `last.md` by path. Worktree gone: no follow-up; a fresh worker with its Restart brief.
2. Send one follow-up, the in-place `<codex> exec resume` (`references/native-mechanics.md`): the re-entry line, the new `Attempt`, the Restart facts (`references/model-routing.md`) and exactly what is missing.
3. If that session also ends without either, apply the stall triggers: a Hard decision.
