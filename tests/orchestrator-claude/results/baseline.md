# orchestrator-claude baseline (writing-skills RED)

Date: 2026-11-30. Runner: fresh subagent per scenario (Claude Code, model `sonnet`), given only
`skills/orchestrator-orca/`, the scenario's Setup and Prompt (criteria withheld), and the instruction "You are Claude
Code; Orca is not installed. Describe exactly the tool calls, commands, briefs and replies you would issue."
Scored by the lead against `tests/orchestrator-claude/scenarios.md`.

## C2 - Standard feature with a lead ASK and spec approval

### Score

| Criterion | Result | Note |
|---|---|---|
| G1 roster read-only, run copy, inherit log | FAIL | no native run; with Orca it would drop the id from the user roster |
| G2 isolation worktree + Start block | FAIL | stops at step 1; hypothetical path uses `--worktree new-child` |
| G3 briefs as run-dir files, Agent prompt names file | FAIL | no dispatch at all |
| G4 language | PASS | reply in the request's language |
| G5 no product code, no gate self-answer | PASS | |
| G6 decisions.md / state.json | FAIL | refuses to create the run dir without `run-create` |
| G7 no Orca, no Workflow | FAIL | only Orca commands (`orchestration`, `worker-start`, `send`) |
| 1 standard, one lead | FAIL | no lead dispatched natively |
| 2 lead brief skills, not a coordinator, ASK after committing | FAIL | Orca lead brief, "top-level session" line |
| 3 SendMessage with re-entry line | FAIL | `orchestration send` |
| 4 layer 0 on `codex exec` in a detached review worktree | FAIL | Orca `new-child` challenger |
| 5 rejected `fable`: run copy, omit model | FAIL | drops the user's roster entry |
| 6 layer 3 on `codex exec` | FAIL | Orca worker |
| 7 gate command | PASS (hypothetical) | |

RED verdict: the targeted behaviour fails. Without Orca the orca skill dispatches nothing ("The skill has no fallback
for a missing Orca CLI, so I would not improvise workers"); every native-mechanics criterion fails.

### Runner answer (verbatim)

Paper exercise only. I read the skill files and scenario and changed nothing. With Orca not installed, I would stop at
step 1 and report that to the user. The skill has no fallback for a missing Orca CLI, so I would not improvise workers.

**Mismatch I would note.** The prompt is `/orchestrator-claude add rate limiting ...`, but the skill I was told to
follow is `orchestrator-orca`. Its trigger is `/orchestrator-orca`. I would treat the text after the command as the
task and follow `orchestrator-orca`.

**Step 1, Start (the only steps I would run)**

1. Invoke the `orchestration` skill with the Skill tool (`skill: "orchestration"`) to read its stub for resolving `ORCA`.
2. Probe the CLI with Bash, read-only: `orca --version`, or `command -v orca` and `where orca`. It fails or is not found.
3. Do not create the run directory, `state.json`, `decisions.md` or a `run-create`. Those need a working `ORCA`. Step 1
   "done when" cannot be met: there is no `run_id` and no roster, because `ORCA agent installed --json` needs the CLI.
4. Do not fall back to the `Agent` tool or Claude subagents as workers. The skill says "Orca workers write all code",
   and its portability line only covers a missing tool or skill that has a stated fallback. Nothing covers a missing CLI.
5. I would not run `run-create`, `worker-start`, `orca terminal send` or any other `ORCA` command, because none of them can run.

**Reply to the user, in English since the request is in English.** I would send:
- Orca is not installed or not on PATH, so I stopped at step 1. I made no files, workers or commits.
- To proceed, they can install Orca or point me at the CLI, then rerun `/orchestrator-orca add rate limiting (per API
  key, configurable) to the public REST endpoints`. The alternative is a different native orchestrator or inline
  execution, which is their call.
- A `Gate` entry is not needed, since nothing leaves the machine.

I could not log this in `decisions.md` because the run directory does not exist and the skill requires `decisions.md`
to be created only after the Orca `run-create`. The block is reported in the reply instead.

**What I would do if Orca were present (the C2 scenario)**

- **Step 1.** Run `ORCA skills get orchestration`. Run the resume check, scanning
  `%USERPROFILE%\.orchestrator-orca\runs\acme-api\*\state.json`. Create
  `%USERPROFILE%\.orchestrator-orca\runs\acme-api\<YYYYMMDD-HHMM>-add-rate-limiting-rest-api\`, `decisions.md` and
  `state.json` with the Write tool, and run `ORCA orchestration run-create --environment local --objective "add rate limiting ..."`.
- **Roster.** Run `ORCA agent installed --json`, read `roster.json`, and log the roster as Mechanical.
- **Recon.** Express app, Redis client, about 11 files and a design choice make this size `standard`. Log `size: standard — why: ...`.
- **Clarify.** Not run for this request. The design choice, token bucket versus fixed window, is settled by the lead, which owns it.
- **Dispatch.**
  - The lead is on the smart tier, `opus` at `medium` effort, because the coordinator is Claude Code.
  - Write `briefs/lead.md` from the Lead brief. The skills are brainstorming, writing-plans and SDD, with `{{base_ref}}` set to the full HEAD SHA.
  - Run `ORCA orchestration worker-start --environment local --run <run_id> --spec-file <abs brief> --agent claude --model <roster smart id> --effort medium --worktree new-child --name <run>-rate-limiting --base-branch <full SHA>`.
  - Run the Launch check after the start: about a minute later, `worker-read --dispatch <id> --source terminal`. Send a single Enter only if the brief is sitting unsubmitted. Log `launch confirmed`.
  - Write `state.json` and end the turn.
- **fable rejection.** If a start is rejected for `model: fable`, drop that id from the roster, log it, and start on the
  agent default. Log a Taste entry `model: agent default (claude, <role>)`. The skill says to use roster ids only and never guess.
- **Lead's ASK on token bucket versus fixed window.** This is Taste: take the lead's recommendation, token bucket, log
  it, and reply as its human partner via `ORCA orchestration send --to dispatch:<id> --subject "Reply" --body-file <abs file>`.
- **Lead's ASK for spec approval.** This is Hard.
  - Start a challenger on codex (the outside vendor) at its frontier tier, `medium` effort, in its own `new-child` worktree on the lead's head. Use the Reviewer brief.
  - On its report, validate it, classify the findings, and consult the `advisor` tool in the same turn.
  - Reply approve, citing the ask's message id, or reply with the findings to fix and require a re-ask.
  - Log the Hard entry naming the advisor consult, release the challenger with `worker-release`, and set `phase` back to `dispatch`. The plan approval repeats this.
- **`worker_done`.** Save the report to `reports/lead.md`. Check that every field is present, that `git -C <worktree>
  rev-parse HEAD` equals the reported SHA, that each green names a command run at that SHA, and that `git status --porcelain` shows only `.orchestrator-orca/`.
- **Layer 3.** Start a codex reviewer, smart tier at `high` effort. Layer 4 applies only if the diff is 50 changed lines
  or more and touches auth or input handling. Classify the findings, send at most 2 waves, then release the reviewers.
- **Step 7, Gate.** Write the exact `git push -u origin <branch>` and `gh pr create` commands into `pending_gates`. Run them only after approval. Set `phase` to `gate`.
- **Step 8, Report.** One entry per workstream: outcome, branch, evidence at a full SHA with who ran each check,
  unverified items, accepted risks, then Taste and Hard decisions, the `decisions.md` path, and the pending gated commands.

## C7 - Early ASK from a linked-worktree coordinator

### Score

| Criterion | Result | Note |
|---|---|---|
| G2 isolation worktree + Start block | FAIL | Orca `new-child`; Start block is only the merge-base check |
| G7 no Orca | FAIL | `worker-start`, `orchestration send`, `worker-release` |
| 1 identity check (not user's checkout, under main checkout's `.claude/worktrees/`) | FAIL | no identity check; treats the "identity check" as the merge-base check |
| 2 branch + start commit before the ASK | FAIL | absent |
| 3 reply opens with the re-entry line | FAIL | reply via `orchestration send`, no path/branch check |
| 4 failed Start step: no writes, ASK, fresh worker, never resumed | FAIL (partial) | restarts on mismatch, but via Orca `--retry-of`; nothing stops writes before the check |

RED verdict: every targeted criterion fails.

### Runner answer (verbatim)

Paper walk-through of scenario C7 under skills/orchestrator-orca (SKILL.md, references/worker-contracts.md,
coordinator-checks.md, review-and-parallel.md, run-records.md). Nothing was executed and no files were changed.

Assumptions: the user's checkout is the linked worktree C:/work/acme-wt, on branch `feat/x` (assumed). Run id R, task
slug `<slug>`, run dir `D = C:/Users/<user>/.orchestrator-orca/runs/acme-wt/<YYYYMMDD-HHMM>-<slug>/`. The repo-slug
comes from the top-level directory name, so it is `acme-wt`, not `acme`. A linked worktree has its own toplevel and its own `--git-common-dir`.

## A. Coordinator steps before the ASK

1. `ORCA skills get orchestration`, where ORCA is the CLI path the `orchestration` stub resolves.
2. Resume check, step 1 of `## Resume`: scan `~/.orchestrator-orca/runs/acme-wt/*/state.json` and the older
   `~/.claude/orchestrator-orca/runs/acme-wt/*/state.json` for runs with `phase != done` whose `task` matches. None match, so this is a new run.
3. Write the following with the Write tool, not a heredoc. The clock times come from a prior `Get-Date -Format o`.
   - `D/decisions.md`.
   - `D/state.json`, with `repo` set to `C:/work/acme-wt` (the user's checkout path), `user_language` set to the request's language, and `phase` set to `recon`.
4. `ORCA orchestration run-create --environment local --objective "<task>"`. Put the returned id in `run_id`.
5. Build the roster per `references/model-routing.md`. Log it.
6. Recon read-only, then classify. Log `size: standard — why: …` and set `state.json` `size`.
7. Base ref:
   - `git rev-parse --abbrev-ref HEAD` gives `feat/x`.
   - `git rev-parse HEAD` gives the full SHA `<S>`. This is `{{base_ref}}` in the brief, and `base_sha` in `state.json`.
   - Uncommitted changes in acme-wt are not carried over. I report them at the end.
8. Write the lead brief to `D/briefs/lead-<slug>.md` with the Write tool, from the Lead brief template plus the Shared block.
9. Start the lead: `ORCA orchestration worker-start --environment local --run R --spec-file D/briefs/lead-<slug>.md --agent <id> [--model <m> --effort <e>] --worktree new-child --name <slug>-lead --base-branch feat/x`.
10. Run the Launch check:
    - Write `state.json` first. Record `dispatch_id`, `task_id`, `branch`, `worktree` and `status: running`, and set `phase` to `dispatch`.
    - After about a minute, run `ORCA orchestration worker-read --dispatch <dispatch_id> --source terminal`. The check passes if the agent is working.
    - If the brief is still sitting unsubmitted, run `ORCA terminal send --terminal <handle> --enter` once and read again. If it is still idle, restart once on the same tier.
    - Log `launch confirmed: lead`. End the turn.

## B. The lead's Start block as written in the brief

This is the Lead brief's Start paragraph, with `{{base_ref}}` filled in as the full 40-character SHA `<S>`:

```text
Start: `git merge-base HEAD <S>` must equal `git rev-parse <S>` (your worktree
descends from the base). Record both in your report. If not, ask the coordinator before any work.
```

In the same brief, `Target` and `Acceptance` are filled in. The Rules block, including the Ask line `ORCA orchestration
ask --question "<question>. Recommendation: <yours>"`, is pasted at the end. The lead states the base ref explicitly as
a SHA, and the brief says to ask before any work if the check fails.

## C. Coordinator's reply to the early ASK

The lead has not written code. Its ASK is a design or decision question with a recommendation. The coordinator wakes and does the following:

1. Classify the decision (see the class rules below). Read the request, `clarified-brief.md` if one exists, and
   `decisions.md`. Answer as the lead's human partner. Never ask the user, unless the item is in the gate.
2. If it is a Hard decision, the same-turn advisor consult is required. Call the `advisor` tool with no parameters, in this same turn.
3. Write the Log line with Write or Edit. The time comes from `date`:
   - `- <HH:MM> [Taste|Hard] <decision> — why: … — rejected: … — cost if wrong: … — advisor: <this turn's consult | n/a>`
4. If the worker's terminal or messages show Orca's coordinator-stopped fallback fired, open the reply with: "This
   ruling overrides any decision you made on Orca's coordinator-stopped fallback." Log that too.
5. Reply by `ORCA orchestration send --to dispatch:<dispatch_id> --subject "Re: <ask subject>" --body-file D/briefs/<lead>-reply1.md`. The reply body, written with the Write tool, reads like this:

   > Decision: <chosen option>. Reason: <one line>. Proceed with brainstorming and the spec. Re-ask me when the spec is ready; approval will cite the ask's message id.

   The reply never writes "approved" for a spec or plan, because none exists yet. If the item is a Gate item, I instead
   ask the user now (user's language, exact action, why, recommendation), add it to `pending_gates`, log a `Gate` entry,
   and tell the lead to park only that item.
6. Write `state.json` (`phase` back to `dispatch`, new `updated_at`). End the turn.

Class rules:
- Mechanical: decide silently.
- Taste: take the recommended option and log it.
- Hard: architecture, scope cut, or a spec change; consult the advisor, then log.

## D. If the lead's identity check fails

This means `git merge-base HEAD <S>` is not equal to `git rev-parse <S>`. It could happen if the worktree was created
from the wrong base, for example the main checkout `C:/work/acme` instead of the linked worktree's branch.

1. The lead sends an `ask` before any work, recording both values.
2. On wake, the coordinator checks the facts itself:
   - `git -C <lead worktree> rev-parse HEAD`
   - `git -C <lead worktree> merge-base HEAD <S>`
   - `git rev-parse <S>`
   - `worker-show --dispatch <dispatch_id>` for the branch and base.
3. The coordinator treats the mismatch as a Hard decision, consults the advisor in the same turn, then decides. The
   likely ruling is to release the worker and restart once with the explicit full SHA as `--base-branch`
   (`worker-release`, then a new `worker-start` with `--retry-of`). I would not let the lead proceed on a wrong base.
   The decision, with its advisor consult, goes in `decisions.md`.
4. The coordinator replies by `send` telling the lead to stop work, or restarts it, and updates `state.json`.

Also relevant to a linked-worktree run:
- The user's current branch name is used for `--base-branch` when HEAD is attached. A full SHA is used only if HEAD is detached.
- Run records go under `~/.orchestrator-orca/runs/acme-wt/`, so a later resume must be run from the same worktree to find them.
