# Review and parallel mode

Layers 0, 3, 4 and DAG mode; layers 1 and 2 (SDD) run inside each lead.

## Worktrees and base

You create every worktree yourself, escalated, under `~/.orchestrator-codex/worktrees/<repo-slug>/<name>` (`references/native-mechanics.md`). Writers (lead, integrator): `git worktree add -b <run>-<workstream> <wt> <base_sha>`, then their own `codex exec`. Reviewers, challengers and lenses: `git worktree add --detach <wt> <head_sha>`, one per review, so reports never collide (a check-runner runs in the worktree it checks). Spawned read-only workers have no worktree and run no checks.

Rule:

- First workstream: the base is the user's current HEAD, full SHA (`git rev-parse HEAD`); record the branch (`git rev-parse --abbrev-ref HEAD`) as the gate's merge target.
- Chained workstream: the base is the previous workstream's validated head SHA; it need not wait for that branch's layer 3 (chained overlap, below).
- Integration worktree: the run's base.
- Pass the base's full SHA as `{{base_ref}}`; the lead checks it at Start (merge-base).
- Uncommitted changes in the user's checkout are not carried over (report them).
- Result branch: the last chained workstream's branch, or the integration branch for parallel runs; confirmed by the reports.

Cleanup: remove your detached review worktrees (escalated `git -C <user's checkout> worktree remove --force <wt>`) as part of their layer's done-when; lead and integrator worktrees stay until the gate is answered. Never delete a branch the run did not create.

## Layer 0: plan challenge

In `references/coordinator-checks.md` (same heading).

## Layer 3: cross-model review

When it runs:

- Standard runs: once, on the lead's branch after the lead reports done.
- Large runs: once per workstream branch before integration, then once more on the integration diff.
- Trivial, small: none.

Reviewer:

- Tier and effort: `references/model-routing.md`; restricted `claude -p` in its own review worktree, its `Verify with:` in a check-runner there (`## Outside agent` in `references/native-mechanics.md`).
- Brief: `## Reviewer brief` (`references/worker-contracts.md`) with the branch, head SHA, its diff file and the contract (spec, plan, clarified brief) only, never the lead's report or claims.
- Validate its report and the check-runner's raw files.

Classify each finding, with a one-line reason per Critical or Important one (log Taste or Hard ones in `decisions.md`):

| Class | Meaning | Action |
|---|---|---|
| contract misread | Reviewer misunderstood the spec or contract | Drop; note why. |
| valid-actionable | Real defect with a clear fix | Send to the lead. |
| valid trade-off | Real, but the current choice is defensible | Decide (Taste or Hard, alone; `## Advisor caps` in `references/coordinator-checks.md`); log it; fix only if reversed. |
| noise | Style, preference, or under 80% confidence | Drop. |

Waves:

1. Send all valid-actionable findings to the lead in one message: write `{{run_dir}}/briefs/<name>-wave<n>.md`, then resume the lead with `codex exec resume` (re-entry line first), once its previous session exited.
2. Re-validate the lead's new report, then start a fresh reviewer on the new head, with the range `<old>..<new>` in `{{target}}` and its diff. Never verify the fix wave yourself instead.
3. At most 2 waves; anything still open is logged as an accepted risk and listed in the final report.

Chained overlap: if workstream N+1 already started from branch N, layer-3 findings on N go to lead N+1 as a named wave (`Review wave <n> for <workstream N>`), fixed on branch N+1. The wave-2 reviewer gets the fix commits' range on N+1. Record the wave in `reviews` with `workstream` N and `fixed_by` N+1; lead N is finished once its report is validated.

Done when the last wave closed (fresh reviewer clean, or 2 waves spent) and its review worktrees are removed.

Outside agent missing, failing or not restricted (`UNAVAILABLE`, not installed, not authenticated, tool restriction rejected): restart once, same tier. If that fails, never ask the user to install or authenticate it and never run it unrestricted: the same-vendor fallback reviewer runs this and the remaining layers (`## Vendor choice` in `references/model-routing.md`), recorded as `reduced coverage: same-vendor review (<reason>)` in `decisions.md` and the final report; never a cross-model pass. The review's status is `reduced`, never the lead's workstream `failed`.

## Layer 4: risk lenses

Trigger: the diff touches any of auth, input handling, the DB or migrations, the file system, crypto, secrets, or payments.

- Skip rule: diffs under about 50 changed lines (`git diff --shortstat <base>...<head>`) skip the fan-out; layer 3 still runs.
- Pick the lenses that apply: security, data-migration, API contract.
- Start the lenses together: one escalated `claude -p` per lens, each in its own review worktree. Each gets the `## Reviewer brief` with its lens in `{{in_scope}}`.
- Dedupe: merge findings that name the same file:line and problem; keep the highest severity. Then classify and send as in layer 3, same wave.

## DAG mode (large runs only)

Preconditions, all required:

- Workstreams have disjoint edit scopes (no file edited by two workstreams).
- Contract-first: the shared contracts (API, schema, types) are written and frozen by a contract task that every dependent task depends on.
- Each lead has its own worktree and its own `codex exec` session.

Shared files, migrations and global state stay sequential (chain them). Lockfiles and generated shared files count as shared: the contract task adds every dependency, dependents never commit those files, and a lead needing another asks.

Steps:

1. Write every workstream into `state.json` with its `"deps"`: the contract task has `"deps": []`, dependents list it. A dependent's brief reads `{{base_ref}}` from `{{run_dir}}/contract-base.txt`, which you write with the frozen contract head SHA before starting dependents.
2. In every poll round, a workstream is ready when it is `pending` and every workstream in its `deps` is `done` (report validated). Start every ready one, at most about 4 running at once: escalated worktree creation, `mkdir` and launch each, then poll them all. Never restart blindly: first check an unseen start (`thread_id`, exec session, worktree).
3. Each start: its own worktree and branch and, for dependents, the contract head SHA as `{{base_ref}}`, plus `-m`/effort per `references/model-routing.md`.
4. Write `state.json` after each start and each settle (`references/run-records.md`).

## Integration

- You start an integrator: a lead worker (Lead brief, smart tier) in its own worktree, branch `<run>-integration` from the run base. Fill `{{skills}}` with none and state in `{{target}}`: merge only, skip brainstorming, writing-plans and SDD.
- The integrator merges the workstream branches locally into the run's integration branch, resolves conflicts, runs the full test suite and reports.
- A local merge into the run's own integration branch is not gated; one into any other branch goes to the user gate.
- Then run layer 3 on the integration diff.

## Stall triggers

Before calling a stall, check the worker: its exec session (running or exited), `git log -1 <branch>` from your checkout, its report file, `.orchestrator-codex/ask.md` and `last.md`. Any of these is then a Hard decision (decided alone, logged):

- started but no activity (`## Launch check` in `references/coordinator-checks.md`);
- no progress across 2 poll rounds that each waited the full yield;
- the same failure repeated twice;
- a merge conflict blocking the queue.

A live stalled worker: stop it (`references/native-mechanics.md`), confirm the session exited, then retry from its last commit in a new worktree (`## Escalation` in `references/model-routing.md`).
