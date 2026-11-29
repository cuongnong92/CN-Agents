# Review and parallel mode

Orchestrator-level review (layers 0, 3 and 4) and the DAG mode for large runs. Layers 1 and 2 (SDD's task and final reviews) run inside each lead, unchanged. `ORCA` is the Orca CLI your session resolved.

## Worktrees and base branch

Every local `worker-start` passes `--environment local --run <run_id>`. Every writing worker (lead, integrator) starts with `--worktree new-child --name <run>-<workstream>` and an explicit `--base-branch <ref>`. Reviewers and lenses also get their own `new-child` worktree (`--name <run>-<workstream>-review<n>`), with `--base-branch <branch under review>`, so checks run at the reviewed head and report files never collide. Read-only research workers may use `--worktree current`, one at a time; concurrent ones get `new-child`.

Rule:

- First workstream: `--base-branch` is the user's current branch (`git rev-parse --abbrev-ref HEAD`), or the full HEAD SHA when HEAD is detached.
- Chained workstream: `--base-branch` is the previous workstream's branch, after its report is validated.
- Integration worktree: `--base-branch` is the run's base (the first workstream's base).
- Pass the same ref's full SHA as `{{base_ref}}` in the brief; the lead checks it at start (`## Lead brief`).
- Uncommitted changes in the user's checkout are not carried over (report them).
- Result branch: the last chained workstream's branch, or the integration branch for parallel runs.

Release: workers in new worktrees may stay open (`keepOpenByDefault`). Release reviewers, lenses and the integrator once their report is validated or the wave closes; leads after their last review wave settles. Use the `worker-release` `next` action that `ORCA orchestration worker-list --environment local --run <run_id>` shows, per `ORCA skills get orchestration --reference references/worker-teardown.md`.

## Layer 0: plan challenge

A lead asks you to approve its spec or plan. Standard and large runs: first start one read-only challenger (agent, tier, effort: `references/model-routing.md`) in its own `new-child` worktree on the lead's head, with the `## Reviewer brief`: the document as `{{target}}`, the clarified brief as `{{inputs}}`, and in `{{in_scope}}` missed requirements, crossed non-goals, risky approach, hidden assumptions, simpler alternative. Log it in `reviews` with the ask's message id; end your turn. On its report, classify as in layer 3, consult the advisor, then reply: approve, or the findings to fix first. One per document; `UNAVAILABLE` is missing coverage. Small runs skip it.

## Layer 3: cross-model review

When it runs:

- Standard runs: once, on the lead's branch after the lead reports done.
- Large runs: once per workstream branch before integration, then once more on the integration diff (merge and conflict resolution only).
- Trivial and small runs: skip it.

Reviewer:

- Agent, tier and effort: `references/model-routing.md`.
- Read-only, in its own `new-child` worktree (above).
- Brief: `## Reviewer brief` (`references/worker-contracts.md`) with the branch, head SHA and the contract (spec, plan, clarified brief) only, never the lead's report or claims.
- Validate its report (`## Validating a report`).

Classify each finding (log Taste or Hard ones in `decisions.md`):

| Class | Meaning | Action |
|---|---|---|
| contract misread | Reviewer misunderstood the spec or contract | Drop; note why. |
| valid-actionable | Real defect with a clear fix | Send to the lead. |
| valid trade-off | Real, but the current choice is defensible | Decide (Taste or Hard); log it; fix only if you reverse the choice. |
| noise | Style, preference, or under 80% confidence | Drop. |

Waves:

1. Send all valid-actionable findings to the lead in one message: `ORCA orchestration send --to dispatch:<dispatch_id> --subject "Review wave <n>" --body-file {{run_dir}}/briefs/<name>-wave<n>.md`.
2. Re-validate the lead's new report (new head SHA), then start a fresh reviewer on the new head, with the range `<old>..<new>` in `{{target}}`.
3. At most 2 waves; anything still open is logged as an accepted risk and listed in the final report.

Reviewer unavailable (`UNAVAILABLE`, or cannot start: not installed or not authenticated): restart once on the same tier. If that fails, treat that agent as absent for this run (never ask the user to authenticate it), log it, and take the next `## Vendor choice` option (`references/model-routing.md`), logged as reduced coverage. Only when none remains, record "cross-model review: missing coverage" in `decisions.md` and the final report; never a pass. A reviewer failure marks that review `unavailable`, never the lead's workstream `failed`.

## Layer 4: risk lenses

Trigger: the diff touches any of auth, input handling, the DB or migrations, the file system, crypto, secrets, or payments.

- Skip rule: diffs under about 50 changed lines (`git diff --shortstat <base>...<head>`) skip the fan-out; layer 3 still runs.
- Pick the lenses that apply: security, data-migration, API contract.
- Start all lens reviewers in one fan-out (one shell command, as in `## DAG mode (large runs only)`, step 2). Each gets the `## Reviewer brief` with its lens in `{{in_scope}}`.
- Dedupe: merge findings that name the same file:line and problem; keep the highest severity. Then classify and send them as in layer 3, in the same wave.

## DAG mode (large runs only)

Preconditions, all required:

- Workstreams have disjoint edit scopes (no file edited by two workstreams).
- Contract-first: the shared contracts (API, schema, types) are written and frozen by a contract task that every dependent task depends on.
- Each lead has its own `new-child` worktree.

Shared files, migrations and global state stay sequential: chain those workstreams instead. Lockfiles and other generated shared files count as shared: the contract task adds every new dependency, dependents never commit those files, and a lead that needs another dependency asks.

Steps:

1. One `ORCA orchestration task-create --environment local --run <run_id> --spec-file <brief> --deps <json_array>` per workstream; the contract task has `--deps '[]'`, dependents list it. A dependent's brief reads `{{base_ref}}` from `{{run_dir}}/contract-base.txt`, which you write with the frozen contract head SHA before starting dependents.
2. On every wake, `task-list --environment local --run <run_id> --ready --brief`, then start the ready tasks, at most about 4 at once, in one shell command. Use the form in `ORCA skills get orchestration --reference references/parallel-start.md`; read receipts and handle unknown outcomes as it says. Never start a spec again blindly.
3. Each start adds `--task <task_id>` to the flags in `## Worktrees and base branch` (dependents: `--base-branch` is the contract task's branch), plus `--agent` and `--model`/`--effort` per `references/model-routing.md`.
4. Write `state.json` after each start and each settle (`references/run-records.md`).

DAG mechanics: `ORCA skills get orchestration --reference references/coordinator-loop.md`.

## Integration

- The orchestrator never edits code. It starts an integrator: a lead worker (Lead brief, smart tier), `--worktree new-child --name <run>-integration --base-branch <run base>`. Fill `{{skills}}` with none and state in `{{target}}`: merge only, skip brainstorming, writing-plans and SDD.
- The integrator merges the workstream branches locally into the run's integration branch, resolves conflicts, runs the full test suite and reports.
- A local merge into the run's own integration branch is not gated; one into any other branch goes to the user gate.
- Then run layer 3 on the integration diff.

## Stall triggers

Before calling a stall, check the worker: `ORCA orchestration worker-list --environment local --run <run_id>`, then `worker-show --dispatch <dispatch_id>`, and `worker-read --dispatch <dispatch_id>`. Any of these is then a Hard decision (advisor, then decide and log):

- no progress across 2 wakes;
- the same failure repeated twice;
- a merge conflict blocking the queue.
