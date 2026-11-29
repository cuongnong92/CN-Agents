# Review and parallel mode

Coordinator-level review (layers 0, 3, 4) and DAG mode. Layers 1 and 2 (SDD's reviews) run inside each lead.

## Worktrees and base

Every writing worker (lead, integrator) is an `Agent` with `isolation: "worktree"`; its worktree starts at the default branch, so its Start block switches to the base SHA on branch `<run>-<workstream>`. Reviewers, challengers and lenses each get their own detached worktree at the reviewed head (outside agent: `git worktree add --detach`; same-vendor fallback: the Reviewer Start), so checks run at the reviewed head and reports never collide. Read-only research workers have no worktree and run no checks.

Rule:

- First workstream: the base is the user's current HEAD, full SHA (`git rev-parse HEAD`); record the branch (`git rev-parse --abbrev-ref HEAD`) as the gate's merge target.
- Chained workstream: the base is the previous workstream's validated head SHA, after its report is validated; it need not wait for that branch's layer 3 (chained overlap, below).
- Integration worktree: the run's base.
- Pass the base's full SHA as `{{base_ref}}`; the lead checks it at Start (merge-base).
- Uncommitted changes in the user's checkout are not carried over (report them).
- Result branch: the last chained workstream's branch, or the integration branch for parallel runs. Branch names come from reports.

Cleanup: a finished agent needs nothing stopped. Remove your own detached review worktrees (`git -C <user's checkout> worktree remove --force <wt>`) as part of their layer's done-when; lead and integrator worktrees stay until the gate is answered. Never delete a branch the run did not create.

## Layer 0: plan challenge

In `references/coordinator-checks.md` (same heading).

## Layer 3: cross-model review

When it runs:

- Standard runs: once, on the lead's branch after the lead reports done.
- Large runs: once per workstream branch before integration, then once more on the integration diff (merge and conflict resolution only).
- Trivial and small runs: none.

Reviewer:

- Tier and effort: `references/model-routing.md`; a background `codex exec` in its own review worktree (`## Outside agent` in `references/native-mechanics.md`).
- Brief: `## Reviewer brief` (`references/worker-contracts.md`) with the branch, head SHA and the contract (spec, plan, clarified brief) only, never the lead's report or claims.
- Validate its report (`references/coordinator-checks.md`).

Classify each finding, with a one-line reason per Critical or Important one (log Taste or Hard ones in `decisions.md`):

| Class | Meaning | Action |
|---|---|---|
| contract misread | Reviewer misunderstood the spec or contract | Drop; note why. |
| valid-actionable | Real defect with a clear fix | Send to the lead. |
| valid trade-off | Real, but the current choice is defensible | Decide (Taste or Hard; advisor caps in `references/coordinator-checks.md`); log it; fix only if reversed. |
| noise | Style, preference, or under 80% confidence | Drop. |

Waves:

1. Send all valid-actionable findings to the lead in one message: write `{{run_dir}}/briefs/<name>-wave<n>.md`, then `SendMessage` it (re-entry line first).
2. Re-validate the lead's new report (new head SHA), then start a fresh reviewer on the new head, with the range `<old>..<new>` in `{{target}}`. Never verify the fix wave yourself instead.
3. At most 2 waves; anything still open is logged as an accepted risk and listed in the final report.

Chained overlap: if workstream N+1 already started from branch N, layer-3 findings on N go to lead N+1 as a named wave (`Review wave <n> for <workstream N>`), fixed on branch N+1. The wave-2 reviewer gets the fix commits' range on N+1. Record the wave in `reviews` with `workstream` N and `fixed_by` N+1; lead N is finished once its report is validated.

Done when the last wave closed (fresh reviewer clean, or 2 waves spent) and its review worktrees are removed.

Outside agent missing or failing (`UNAVAILABLE`, not installed, not authenticated): restart once, same tier. If that fails, never ask the user to install or authenticate it: the same-vendor fallback reviewer runs this and the remaining layers (`## Vendor choice` in `references/model-routing.md`), recorded as `reduced coverage: same-vendor review (<reason>)` in `decisions.md` and the final report; never a cross-model pass. The review's status is `reduced`, never the lead's workstream `failed`.

## Layer 4: risk lenses

Trigger: the diff touches any of auth, input handling, the DB or migrations, the file system, crypto, secrets, or payments.

- Skip rule: diffs under about 50 changed lines (`git diff --shortstat <base>...<head>`) skip the fan-out; layer 3 still runs.
- Pick the lenses that apply: security, data-migration, API contract.
- Start all lens reviewers in one message: one background command per lens, each in its own review worktree. Each gets the `## Reviewer brief` with its lens in `{{in_scope}}`.
- Dedupe: merge findings that name the same file:line and problem; keep the highest severity. Then classify and send them as in layer 3, in the same wave.

## DAG mode (large runs only)

Preconditions, all required:

- Workstreams have disjoint edit scopes (no file edited by two workstreams).
- Contract-first: the shared contracts (API, schema, types) are written and frozen by a contract task that every dependent task depends on.
- Each lead has its own isolation worktree.

Shared files, migrations and global state stay sequential: chain those workstreams instead. Lockfiles and other generated shared files count as shared: the contract task adds every new dependency, dependents never commit those files, and a lead that needs another dependency asks.

Steps:

1. Write every workstream into `state.json` with its `"deps"`: the contract task has `"deps": []`, dependents list it. A dependent's brief reads `{{base_ref}}` from `{{run_dir}}/contract-base.txt`, which you write with the frozen contract head SHA before starting dependents.
2. On every wake, a workstream is ready when it is `pending` and every workstream in its `deps` is `done` (report validated). Start every ready one, at most about 4 running at once, with several `Agent` calls in one message. Never start a brief again blindly: first check a start whose outcome you did not see (agent id, notification, worktree).
3. Each start: the Start block with its own branch and, for dependents, the contract head SHA as `{{base_ref}}`, plus `model`/`effort` per `references/model-routing.md`.
4. Write `state.json` after each start and each settle (`references/run-records.md`).

## Integration

- You start an integrator: a lead worker (Lead brief, smart tier) in its own isolation worktree, branch `<run>-integration` from the run base. Fill `{{skills}}` with none and state in `{{target}}`: merge only, skip brainstorming, writing-plans and SDD.
- The integrator merges the workstream branches locally into the run's integration branch, resolves conflicts, runs the full test suite and reports.
- A local merge into the run's own integration branch is not gated; one into any other branch goes to the user gate.
- Then run layer 3 on the integration diff.

## Stall triggers

Before calling a stall, check the worker: its notifications, `git -C <worktree> log -1`, its report file and `.orchestrator-claude/ask.md`. Any of these is then a Hard decision (advisor, then decide and log):

- started but no activity (`## Launch check` in `references/coordinator-checks.md`);
- no progress across 2 wakes;
- the same failure repeated twice;
- a merge conflict blocking the queue.

A live stalled agent: `TaskStop`, confirm it stopped, then retry from its last commit in a new worktree (`## Escalation` in `references/model-routing.md`).
