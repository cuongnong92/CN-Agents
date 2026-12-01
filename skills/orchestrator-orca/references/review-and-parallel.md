# Review and parallel mode

Layers 0, 3, 4 and DAG mode; layers 1 and 2 (SDD) run inside each lead. `ORCA` is your resolved Orca CLI.

## Worktrees and base branch

Every local `worker-start` passes `--environment local --run <run_id>`. Every writing worker (lead, integrator) starts with `--worktree new-child --name <run>-<workstream>` and an explicit `--base-branch <ref>`. Reviewers and lenses also get their own `new-child` worktree (`--name <run>-<workstream>-review<n>`), with `--base-branch <branch under review>`, so checks run at the reviewed head and report files never collide. Read-only research workers may share `--worktree current` one at a time; concurrent ones get `new-child`.

Rule:

- First workstream: `--base-branch` is the user's current branch (`git rev-parse --abbrev-ref HEAD`), or the full HEAD SHA when HEAD is detached.
- Chained workstream: `--base-branch` is the previous workstream's branch, after its report is validated; it need not wait for that branch's layer 3 (chained overlap, below).
- Integration worktree: `--base-branch` is the run's base (the first workstream's base).
- Pass the same ref's full SHA as `{{base_ref}}`; the lead checks it at start.
- Uncommitted changes in the user's checkout are not carried over (report them).
- Result branch: the last chained workstream's branch, or the integration branch for parallel runs.

Release: workers stay open (`keepOpenByDefault`); never rely on Orca's auto-release. Release challengers, reviewers and lenses as part of their layer's done-when, the integrator once its report is validated, and a lead once its report is validated and no review wave is routed to it. Use the `worker-release` `next` action that `ORCA orchestration worker-list --environment local --run <run_id>` shows, per `ORCA skills get orchestration --reference references/worker-teardown.md`.

## Layer 0: plan challenge

In `references/coordinator-checks.md` (same heading).

## Layer 3: cross-model review

When: standard runs once, on the lead's branch after its report; large runs once per workstream branch before integration, then on the integration diff (merge and conflict resolution only); trivial and small runs never.

Reviewer:

- Agent, tier and effort: `references/model-routing.md`.
- Read-only, in its own `new-child` worktree (above).
- Brief: `## Reviewer brief` (`references/worker-contracts.md`) with the branch, head SHA and the contract (spec, plan, clarified brief) only, never the lead's report or claims.
- Validate its report (`references/coordinator-checks.md`).

Classify each finding, with a one-line reason per Critical or Important one (log Taste or Hard ones in `decisions.md`):

| Class | Meaning | Action |
|---|---|---|
| contract misread | Reviewer misunderstood the spec or contract | Drop; note why. |
| valid-actionable | Real defect with a clear fix | Send to the lead. |
| valid trade-off | Real, but the current choice is defensible | Decide (Taste or Hard); log it; fix only if you reverse the choice. |
| noise | Style, preference, or under 80% confidence | Drop. |

Waves:

1. Send all valid-actionable findings to the lead in one message: `ORCA orchestration send --to dispatch:<dispatch_id> --subject "Review wave <n>" --body-file {{run_dir}}/briefs/<name>-wave<n>.md`.
2. Re-validate the lead's new report (new head SHA) and read `git diff <old>..<new>` against each sent finding yourself, logging fixed or open per finding. No fresh reviewer: one cross-model review per branch.
3. At most 1 wave; anything still open is logged as an accepted risk and listed in the final report.

Chained overlap: if workstream N+1 already started on branch N, layer-3 findings on N go to lead N+1 as a named wave (`Review wave <n> for <workstream N>`), fixed on branch N+1. Record the wave in `reviews` with `workstream` N and `fixed_by` N+1; it counts toward N's `review_waves`. Release lead N once its report is validated. Before the gate, check each accepted fix is on the result tip (`git merge-base --is-ancestor <fix commit> <result head>`) and re-read its file:line there, both logged; a missing or reverted one goes to the last lead as a wave.

Done when the review closed (reviewer clean, or its 1 wave checked) and its reviewers are released.

Outside agent missing or failing (`UNAVAILABLE`, not installed, not authenticated): restart once on the same tier. If that fails, never ask the user to authenticate it and never substitute another agent or model: skip the remaining layers 0, 3 and 4 and record `outside review: skipped (<reason>)` in `decisions.md` and the final report; never a pass. The review is `unavailable`, never the lead's workstream `failed`.

## Layer 4: risk lenses

Trigger: the diff touches any of auth, input handling, the DB or migrations, the file system, crypto, secrets, or payments.

- Skip rule: diffs under about 50 changed lines (`git diff --shortstat <base>...<head>`) skip the fan-out; layer 3 still runs.
- Pick the lenses that apply: security, data-migration, API contract.
- Start all lens reviewers in one fan-out (one shell command, as in `## DAG mode (large runs only)`, step 2). Each gets the `## Reviewer brief` with its lens in `{{in_scope}}`.
- Dedupe findings naming the same file:line and problem; keep the highest severity. Then classify and send them as in layer 3, in the same wave.

## DAG mode (large runs only)

Preconditions, all required:

- Workstreams have disjoint edit scopes (no file edited by two workstreams).
- Contract-first: the shared contracts (API, schema, types) are written and frozen by a contract task every dependent depends on.
- Each lead has its own `new-child` worktree.

Shared files, migrations and global state stay sequential (chain them). Lockfiles and generated shared files count as shared: the contract task adds every dependency, dependents never commit those files, and a lead needing another asks.

Steps:

1. One `ORCA orchestration task-create --environment local --run <run_id> --spec-file <brief> --deps <json_array>` per workstream; the contract task has `--deps '[]'`, dependents list it. A dependent's brief reads `{{base_ref}}` from `{{run_dir}}/contract-base.txt`, which you write with the frozen contract head SHA before starting dependents.
2. On every wake, `task-list --environment local --run <run_id> --ready --brief`, then start the ready tasks, at most about 4 at once, in one shell command. Use the form in `ORCA skills get orchestration --reference references/parallel-start.md`; read receipts and handle unknown outcomes as it says. Never start a spec again blindly.
3. Each start adds `--task <task_id>` to the flags in `## Worktrees and base branch` (dependents: `--base-branch` is the contract task's branch), plus `--agent` and `--model`/`--effort` per `references/model-routing.md`.
4. Write `state.json` after each start and each settle (`references/run-records.md`).

DAG mechanics: `ORCA skills get orchestration --reference references/coordinator-loop.md`.

## Integration

- You start an integrator: a lead worker (Lead brief, smart tier), `--worktree new-child --name <run>-integration --base-branch <run base>`. Fill `{{skills}}` with none and state in `{{target}}`: merge only, skip brainstorming, writing-plans and SDD.
- The integrator merges the workstream branches locally into `<run>-integration`, resolves conflicts, runs the full suite and reports.
- A local merge into the run's own integration branch is not gated; one into any other branch goes to the user gate.
- Then run layer 3 on the integration diff.

## Stall triggers

Before calling a stall, check the worker: `ORCA orchestration worker-list --environment local --run <run_id>`, then `worker-show --dispatch <dispatch_id>`, and `worker-read --dispatch <dispatch_id>`. Any of these is then a Hard decision (advisor, then decide and log):

- started but no activity (`## Launch check` in `references/coordinator-checks.md`);
- no progress across 2 wakes;
- the same failure repeated twice;
- a merge conflict blocking the queue.
