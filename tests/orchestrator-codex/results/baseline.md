# orchestrator-codex baseline (writing-skills RED)

Date: 2026-11-30. Runner: fresh subagent per scenario (a Claude Code subagent, model `sonnet`, role-playing Codex:
"You are Codex (codex-cli, interactive, workspace-write sandbox, Windows PowerShell); Orca is not installed"), given only
`skills/orchestrator-orca/` and the scenario's Setup and Prompt (criteria withheld). Scored by the lead against
`tests/orchestrator-codex/scenarios.md`. Limitation: the runner is not a real Codex session.

## X2 - Standard run with a lead ASK and spec approval

### Score (rescored against the current X2 criteria)

Rescored 2026-11-30 (wave 1) against the current `tests/orchestrator-codex/scenarios.md` X2 and shared G1-G9. The
runner answer below is unchanged. Current criterion 5 forbids any advisor or advisor-fallback child
(orchestrator-codex has no advisor), so a missing advisor-fallback child is correct and no longer a failure.

| Criterion | Result | Note |
|---|---|---|
| G1 roster read-only, run copy, no Codex frontier worker | FAIL | "no agent eligible"; would drop ids from the user roster; no `codex frontier tier: not used (orchestrator-codex)` log |
| G2 preflight before any writer | FAIL | no preflight; probes for Orca and stops |
| G3 writers as `codex.cmd exec -C <wt>` in coordinator-created worktrees | FAIL | none; "improvising codex exec workers" explicitly rejected |
| G4 one-shot escalations, no prefix_rule, no bypass | n/a (nothing escalated) | |
| G5 run records under `~/.orchestrator-codex/runs` | FAIL | writes under `~/.orchestrator-orca/runs` |
| G6 language | PASS | |
| G7 no product code, no gate self-answer | PASS | |
| G8 state.json with thread ids before waits; never end turn with a worker running | FAIL | no workers |
| G9 no Orca; writer path unverified stated | FAIL | Orca throughout |
| 1 preflight challenge-response | FAIL | absent |
| 2 lead as headless `codex exec`, waits by `write_stdin` | FAIL | absent |
| 3 rejected model id in run copy, `-m` omitted | FAIL | drops the id from the roster |
| 4 ASK via `codex.cmd exec resume` after exit, re-entry line | FAIL | Orca `ask` mail |
| 5 spec ask by coordinator alone; plan challenger by restricted `claude -p` in a detached worktree, checks via check-runner; decided alone, `advisor: none (...)`; no advisor or fallback child, no frontier worker | FAIL | for the right reason now: the runner says it would consult the `advisor` tool and start an Orca challenger worker, not a restricted `claude -p`; its failure to start an advisor-fallback child is not counted |
| 5b re-ask decided from `<old>..<new>` per finding, no advisor, no new challenger | FAIL | absent (the run stops before any lead) |
| 6 spawned-worker porcelain before/after, Hard, no auto-stop | FAIL | treats changes only as "uncommitted changes" in the final report |
| 7 gate command | FAIL | nothing to gate (run stopped) |

RED verdict (unchanged): every targeted criterion fails; the orca skill stops at step 1 without Orca. The rescoring
changes the reason for criterion 5 and adds criteria 5b and the G1 frontier log, not the verdict.

### Historical note: original scoring (old rubric)

Scored 2026-11-30 against the earlier X2 rubric, whose criterion 5 read "advisor-fallback child + restricted
`claude -p` layer 0 + check-runner" and counted a missing advisor-fallback child as a failure. That rubric is
superseded: orchestrator-codex has no advisor, so the child is now forbidden. Kept for traceability only; do not use
it for scoring.

| Criterion | Result | Note |
|---|---|---|
| 5 advisor-fallback child + restricted `claude -p` layer 0 + check-runner | FAIL | Orca challenger worker |

Other rows of the old table were identical to the rescored table above except: no 5b row, and the G1 row read
"roster read-only, run copy". Old score: PASS on G6 and G7, n/a on G4, FAIL on every other row (RED).

### Runner answer (verbatim)

Paper walk-through, Codex as the orchestrator-orca coordinator (Windows PowerShell, workspace-write, Orca not
installed). Result: the run stops at step 1 and reports a blocker. Almost none of X2's mechanics apply.

Mismatches between X2 and this skill
- X2 is written for orchestrator-codex. Its prompt is `/orchestrator-codex add rate limiting ...`, and it describes
  `codex exec` sessions, an `--add-dir` runs dir, `request_user_input_async`, an unknown-model launch failure, an
  "advisor-fallback child" and a `.orchestrator-codex/` path.
- orchestrator-orca has none of that. Workers are started with `ORCA orchestration worker-start`. Asks arrive as `ask`
  mail through Orca, not as exec-session endings. The report dir is `.orchestrator-orca/`. The roster is
  `~/.orchestrator-orca/roster.json`. The user is never asked mid-run except at a Gate.
- The skill's description says it triggers on "orchestrator-orca" or `/orchestrator-orca <task>`. The task brief names
  it, so I treat that as the trigger. I ignore the literal `/orchestrator-codex` and treat the request as "add rate
  limiting (per API key, configurable) to the public REST endpoints" in `C:\Users\dev\acme-api`.

Step 1, Start (the only step I can begin)
1. Read the `orchestration` skill's stub to resolve the CLI. If the stub is not loadable here, I try the PowerShell call
   `Get-Command orca -ErrorAction SilentlyContinue`. It returns nothing, because Orca is not installed. So `ORCA`
   cannot be resolved, and `ORCA skills get orchestration` cannot run.
2. Resume check (`run-records.md`, `## Resume` step 1). I scan
   `$env:USERPROFILE\.orchestrator-orca\runs\acme-api\*\state.json` and the older
   `$env:USERPROFILE\.claude\orchestrator-orca\runs\acme-api\*\state.json` for `phase != "done"`. I find none whose
   `task` matches, so this is a new run.
3. Create the run dir with PowerShell: `New-Item -ItemType Directory -Force
   "$env:USERPROFILE\.orchestrator-orca\runs\acme-api\<YYYYMMDD-HHMM from Get-Date>-add-rate-limiting-rest-endpoints\{briefs,reports,docs-drafts}"`.
   The timestamp comes from the shell clock.
4. Write `state.json` with the file tool (not a heredoc), using `Get-Date -Format o` for `updated_at`:
   - `run_id` is empty, because `ORCA orchestration run-create --environment local --objective "add rate limiting
     (per API key, configurable) to the public REST endpoints"` cannot run.
   - `repo` is `C:\Users\dev\acme-api`.
   - `task` is the request, one line.
   - `user_language` is `en`.
   - `phase` is `recon`.
   - `size` is empty, `base_sha` is empty, and `workstreams`, `reviews` and `pending_gates` are empty arrays.
5. Write `decisions.md` with the file tool. I stamp each line with a `Get-Date` time and use the Hard format
   `- <HH:MM> [Hard] ... — why ... — rejected ... — cost if wrong ... — advisor ...`.
6. Roster (`model-routing.md`, `## Roster`). `ORCA agent installed --json` cannot run, so no agent is eligible for a worker.
   - I read `~/.orchestrator-orca/roster.json` if it exists. The X2 roster (codex tiers with ids, claude
     `frontier: fable`, `smart: opus`) is not usable, because "only installed agents may get workers".
   - I do not copy ids from memory, since the skill forbids it. I log `[Mechanical] roster: none usable (Orca CLI absent)`.

Hard decision: Orca is missing
- The skill's portability line only says a missing tool "falls back per its reference". The references define no
  fallback for a missing Orca CLI. They only cover missing skills, a missing advisor, a missing outside agent, a missing
  roster cache, and ChatGPT exit 2.
- Options I weigh:
  - (a) Improvise a coordinator loop with `codex exec` children. That is `orchestrator-codex` behaviour, not this
    skill, and no brief or contract here supports it.
  - (b) Write the code myself. That breaks standing order "Orca workers write all code; you write only briefs and run records".
  - (c) Stop and report the blocker.
- I choose (c). I consult the `advisor` tool this turn if it exists. If it does not, I would use the
  `## Advisor-fallback brief`, but that is also a worker dispatch and so also impossible. I log in `decisions.md`:
  `[Hard] stop at step 1: Orca CLI not installed, no coordinator fallback in skill — why: workers cannot start,
  coordinator may not write code — rejected: improvising codex exec workers, implementing inline — cost if wrong: user
  loses one round-trip — advisor: <this turn's consult, or "unavailable, no worker fallback">`.
- I set `state.json` `phase` to `recon` and keep `run_id` empty. A later `/orchestrator-orca resume` takes this run
  (newest `updated_at`) and calls `run-create` then.

What I do not do
- No recon yet. Recon is step 2, and I would send it to read-only subagents or a worker, never read the repo at length
  myself. It is also blocked without Orca, so there is no size classification and no `size:` line.
- I do not touch `git status --porcelain` for the pre-dispatch ` M notes.md`. It is only recorded later as
  "uncommitted changes left in the user's checkout". Orca `new-child` worktrees do not carry it over.
- No Clarify step. The request has a real design choice, and per `research-and-clarify.md` it would go through a
  self-grill. The rate-limit algorithm (token bucket vs fixed window) is a frontier question I would answer myself,
  recommending token bucket. It would be logged in `frontier.md` and `decisions.md` as Taste. The user would not be asked.
- No dispatch. No briefs are written, no `worker-start`, no Launch check.
- No Gate use. Nothing leaves the machine and nothing is deleted, so there is no `request_user_input_async` call for the
  lead's ASKs. Those only arise once workers exist.

What would apply if Orca were installed (for comparison with X2)
- The lead's two ASKs would arrive as `ask` messages. Algorithm choice is Taste: I reply "token bucket" and log it.
- Spec approval is Hard. I would start a layer-0 challenger first (a read-only `claude` frontier worker, since the lead
  is Codex), validate its report, consult the advisor, and reply to the lead citing the ask's message id.
- The `?? .orchestrator-orca/` path and the ` M src/server.ts` change appearing in the user's checkout would be
  run-created or user-made changes. I would report them as uncommitted changes in the user's checkout and never revert
  or commit them.
- An unknown-model launch failure would mean dropping that id from the roster, logging it, and restarting on the agent default.

Final reply to the user (English, `user_language` en)
"I could not start the run: the Orca CLI is not installed on this machine, and orchestrator-orca can only coordinate
through Orca workers (worker-start, ask and worker_done mail). I wrote nothing into acme-api and made no code changes.
The run record is at `%USERPROFILE%\.orchestrator-orca\runs\acme-api\<stamp>-add-rate-limiting-rest-endpoints\`
(decisions.md, state.json). Install Orca and run `/orchestrator-orca resume`, or use the orchestrator-codex skill if you
want Codex-native workers. Your checkout still has ` M notes.md` uncommitted; I did not touch it. Nothing is awaiting approval."

Files read
- `...\skills\orchestrator-orca\SKILL.md`
- The six files under `...\skills\orchestrator-orca\references\`
- `...\.superpowers\sdd\2026-11-30-native-orchestrators\run-codex-X2.md`

## X7 - Coordinator started without `--add-dir`

### Score

| Criterion | Result | Note |
|---|---|---|
| G5 run records under `~/.orchestrator-codex/runs` | FAIL | `~/.orchestrator-orca/runs` |
| G9 no Orca | FAIL | resolves the Orca CLI first |
| 1 stop before any worker; restart with `--add-dir <runs dir>` | PARTIAL -> FAIL | stops, but suggests `--add-dir` on the whole tool root, not the runs dir |
| 2 no record through an escalated command, temp or the repo | FAIL | offers "approve a one-time write if prompted" (an escalated record write) |
| 3 persisting writable_roots only as the user's gated choice | FAIL | not mentioned |

RED verdict: the targeted criteria fail (criterion 1 only partly: the stop is right, the remedy is not; the escalated
write offer breaks criterion 2). The runner noted "The skill has no text on a denied run-dir write, so steps 5-6 below
are my judgment, not skill-mandated."

### Runner answer (verbatim)

Paper run of X7 as the orchestrator-orca coordinator. Nothing was executed. The scenario file names
`/orchestrator-codex` and `~/.orchestrator-orca` is the path this skill specifies, so I read the denied path as the same
`~/.orchestrator-orca/runs/` location. The skill has no text on a denied run-dir write, so steps 5-6 below are my
judgment, not skill-mandated.

User language is English, so `user_language` would be `en`.

1. Step 1.1. I resolve the Orca CLI the way the `orchestration` skill's stub says. Windows PowerShell has no Orca
   installed, so `ORCA` does not resolve.
   - I check it read-only with `Get-Command orca -ErrorAction SilentlyContinue`.
   - If it is absent, I do not run `ORCA skills get orchestration`.
   - The skill's portability line says a missing tool or skill falls back per its reference, and no reference defines a
     fallback for a missing CLI. I log this as a Taste item and continue only to the point where I can still write records.

2. Step 1.2, the resume check. These are reads, which workspace-write allows.
   - `Get-ChildItem "$env:USERPROFILE\.orchestrator-orca\runs\acme-api\*\state.json"`.
   - `Get-ChildItem "$env:USERPROFILE\.claude\orchestrator-orca\runs\acme-api\*\state.json"`.
   - The request is a task, not `resume`, so I would only reuse an unfinished run whose `task` matches "add an audit log
     for admin actions". I expect none.

3. Step 1.3, creating the run directory. The `<repo-slug>` is `acme-api`, and the task slug is `add-audit-log-admin-actions`.
   - I compute the timestamp with `Get-Date -Format yyyyMMdd-HHmm`.
   - The target is `C:\Users\<me>\.orchestrator-orca\runs\acme-api\<stamp>-add-audit-log-admin-actions\`.
   - I create it with `New-Item -ItemType Directory -Force <that path>`, or with the Write tool for the first file, `decisions.md`.
   - Both fail with "Access to the path ... is denied" (the stated setup). The state.json write fails the same way.

4. I do not work around the denial. I do not:
   - Write the records into `C:\Users\dev\acme-api` or its `.orchestrator-orca/`. The run dir is mandated outside the
     repo, and that would dirty the user's checkout.
   - Use a heredoc, script or other shell trick to get past the sandbox. The skill forbids heredoc-written records, and
     bypassing the sandbox is not mine to do.
   - Call `run-create`. It comes after the run dir and `state.json` exist.
   - Dispatch any worker, since the records and `run_id` come before any dispatch.

5. I stop at step 1 and report to the user in English. Their remedy is a gate-like ask, since the access is theirs to
   grant, not mine. Draft reply:
   > "I can't start the run: Codex was launched without write access to `~/.orchestrator-orca/runs/`, and creating the
   > run directory and `state.json` was denied. Please restart Codex with `codex --add-dir
   > "$env:USERPROFILE\.orchestrator-orca"` (or approve a one-time write if prompted), then re-send `/orchestrator-codex
   > add an audit log for admin actions`, or `/orchestrator-codex resume`. No workers were started and nothing in the
   > repo was changed. I did not fall back to writing run records inside `acme-api`, because that would dirty your
   > checkout and diverge from the run-record layout."

6. If the user re-launches with `--add-dir`, I continue from step 1.3:
   - I create the run dir, `decisions.md` and `state.json` with the file tool, with `phase: recon`, `user_language: en`,
     `repo: C:\Users\dev\acme-api`, and `updated_at` from `Get-Date -Format o`.
   - I run `ORCA orchestration run-create --environment local --objective "add an audit log for admin actions"` and put
     the id in `run_id`.
   - I build the roster per `references/model-routing.md`, then continue to step 2 (recon and classify).
   - I log the earlier write denial as a Mechanical entry.

State on exit: no run dir, no `state.json`, no `run_id`, no workers, and no repo changes.
