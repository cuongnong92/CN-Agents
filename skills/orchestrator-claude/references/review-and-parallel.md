# Review and parallel mode

Layers 0, 3, 4 and DAG mode; layers 1 and 2 (SDD) run inside each lead.

## Worktrees and base

Every writing worker (lead, integrator) is an `Agent` with `isolation: "worktree"`; its Start block switches to the base SHA on branch `<run>-<workstream>`. Reviewers, challengers and lenses each get their own detached worktree at the reviewed head (`references/native-mechanics.md`), so reports never collide. Read-only research workers have no worktree and run no checks.

Rule:

- First workstream: the base is the user's current HEAD, full SHA (`git rev-parse HEAD`); record the branch (`git rev-parse --abbrev-ref HEAD`) as the gate's merge target.
- Chained workstream: the base is the previous workstream's validated head SHA, after its report is validated; it need not wait for that branch's layer 3 (chained overlap, below).
- Integration worktree: the run's base.
- Pass the base's full SHA as `{{base_ref}}`; the lead checks it at Start (merge-base).
- Uncommitted changes in the user's checkout are not carried over (report them).
- Result branch: the last chained workstream's branch, or the integration branch for parallel runs. Branch names come from reports.

Cleanup: when a review closes and its reviewer's exit is confirmed, archive its declared artifacts into `reports/`, then `git -C <user's checkout> worktree remove <wt>` (plain, never `--force`); ignored run files (info/exclude) do not block it; a refused (dirty) one is kept and reported. Lead and integrator worktrees: after the terminal review (`references/run-records.md`). Never delete a branch the run did not create.

## Layer 0: plan challenge

In `references/coordinator-checks.md` (same heading).

## Layer 3: cross-model review

When: standard runs once, on the lead's branch after its report; large runs once per workstream branch before integration, then on the integration diff (merge and conflict resolution only); trivial and small runs never.

Reviewer:

- Tier and effort: `references/model-routing.md`; a background `codex exec` in its own review worktree (`## Outside agent` in `references/native-mechanics.md`).
- Brief: `## Reviewer brief` (`references/worker-contracts.md`) with the branch, head SHA and the contract (spec, plan, clarified brief) only, never the lead's report or claims.
- Validate its report (`references/coordinator-checks.md`).

Classify each finding, with a one-line reason per Critical or Important one (log Taste or Hard ones in `decisions.md`):

- contract misread (reviewer misunderstood the spec or contract): drop; note why.
- valid-actionable (real defect with a clear fix): send to the lead.
- valid trade-off (real, but the current choice is defensible): decide (Taste or Hard; advisor caps in `references/coordinator-checks.md`); log it; fix only if reversed.
- noise (style, preference, or under 80% confidence): drop.

Waves:

1. Send all valid-actionable findings to the lead in one message: write `{{run_dir}}/briefs/<name>-wave<n>.md`, then `SendMessage` it (re-entry line first).
2. Re-validate the lead's new report (new head SHA) and read `git diff <old>..<new>` against each sent finding yourself, logging fixed or open per finding. No fresh reviewer: one cross-model review per branch.
3. At most 1 wave; anything still open is logged as an accepted risk and listed in the final report.

Chained overlap: if a later workstream already started from branch N, layer-3 findings on N go to the newest started link of the chain (N+1, or N+2 if it already branched from N+1) as a named wave (`Review wave <n> for <workstream N>`), fixed on its branch. Record the wave in `reviews` with `workstream` N and `fixed_by` N+1 (or that later link); the wave counts toward N's `review_waves`, not the fixer's; lead N is finished once its report is validated. Before the gate, check each accepted fix is on the result tip (`git merge-base --is-ancestor <fix commit> <result head>`) and re-read its file:line there (still fixed), both logged; a missing or reverted one goes to the last lead as a wave.

Done when the review closed (reviewer clean, or its 1 wave checked) and its review worktrees are removed (or kept and reported).

Outside agent missing or failing (`UNAVAILABLE`, not installed, not authenticated): restart once, same tier; then the same-vendor fallback runs this and the remaining layers (`## Vendor choice` in `references/model-routing.md`), logged and reported as `reduced coverage: same-vendor review (<reason>)`, never a cross-model pass; never ask the user to install or authenticate it. The review is `reduced`; the lead's workstream is not `failed`.

## Layer 4: risk lenses

Trigger: the diff touches any of auth, input handling, the DB or migrations, the file system, crypto, secrets, or payments.

- Skip rule: diffs under about 50 changed lines (`git diff --shortstat <base>...<head>`) skip the fan-out; layer 3 still runs.
- Pick the lenses that apply: security, data-migration, API contract.
- Start all lenses in one message: one background command each, in its own review worktree. Each gets the `## Reviewer brief` with its lens in `{{in_scope}}`.
- Dedupe findings naming the same file:line and problem; keep the highest severity. Then classify and send as in layer 3, same wave.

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

- The integrator: a lead worker (Lead brief, smart tier) in its own isolation worktree, branch `<run>-integration` from the run base; `{{skills}}` none, and `{{target}}` says merge only, skip brainstorming, writing-plans and SDD.
- The integrator merges the workstream branches locally into the run's integration branch, resolves conflicts, runs the full test suite and reports.
- A local merge into the run's own integration branch is not gated; one into any other branch goes to the user gate.
- Then run layer 3 on the integration diff.

## Stall triggers

Before calling a stall, check the worker's notifications, `git -C <worktree> log -1`, report file and `.orchestrator-claude/ask.md`. Each of these is a Hard decision (advisor, then decide and log):

- started but no activity (`## Launch check` in `references/coordinator-checks.md`);
- no progress across 2 wakes;
- the same failure repeated twice;
- a merge conflict blocking the queue.

A live stalled agent: `TaskStop`, confirm it stopped, then retry from its last commit in a new worktree (`## Escalation` in `references/model-routing.md`).
