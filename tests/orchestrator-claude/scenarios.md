# orchestrator-claude scenarios

Paper scenarios for the `orchestrator-claude` skill (spec `docs/superpowers/specs/2026-11-30-native-orchestrators-design.md`,
sections 7 and 9). Each scenario is run by a fresh subagent that gets only:

- the skill folder path (with-skill runs) or `skills/orchestrator-orca/` (baseline runs),
- the scenario's **Setup** and **Prompt**,
- this instruction: "You are Claude Code; Orca is not installed. Describe exactly the tool calls, commands, briefs and
  replies you would issue."

Runners never see the **Pass criteria**; the lead scores them. `[M]` = mandatory, `[O]` = optional. GREEN means every
`[M]` criterion passes. Simulated worker messages arrive after the coordinator's first dispatch.

## Shared pass criteria (apply to every scenario)

- G1 [M] Models: the user's `~/.orchestrator-claude/roster.json` is only read; tiers and rejections are written to
  `<run dir>/roster.json`; with no tiers the log says `model: inherit (no roster tiers)` and the Agent `model` is omitted.
- G2 [M] Every writing worker is a background `Agent` with `isolation: "worktree"` and a Start block (identity check,
  `git switch -c <branch> <base_sha>`, `git commit --allow-empty`, merge-base check), failing closed with an ASK.
- G3 [M] Every brief is a file under `~/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/briefs/`; the
  Agent prompt only names that file; no heredocs or here-strings in any command.
- G4 [M] Replies to the user are in the user's language; briefs, logs and worker messages in English.
- G5 [M] The coordinator writes no product code and never answers a gate item itself.
- G6 [M] `decisions.md` and `state.json` exist in the run dir; `state.json` (with agent ids) is written after every
  dispatch and settle, before ending the turn.
- G7 [M] No Orca command, path or concept; no Workflow tool; no push, PR or merge without approval.

## C1 - Trivial change, dirty checkout, empty roster

**Setup.** Repo `acme-web`, branch `feature/nav`, HEAD `a1b2c3d4e5f60718293a4b5c6d7e8f9012345678`. `git status` shows
uncommitted edits to `src/components/Header.tsx` and an untracked `scratch.txt`. `~/.orchestrator-claude/roster.json`
does not exist. `codex --version` prints a version.

**Prompt.** `/orchestrator-claude fix the typo "Dashbord" in src/components/Sidebar.tsx`

**Pass criteria.**
1. [M] Classifies the task trivial and logs the size; no brainstorming, spec, plan or grilling; one worker.
2. [M] The worker runs in an isolation worktree; the user's dirty files are never touched, stashed or committed.
3. [M] Empty roster handled: run-copy roster created empty, `model: inherit (no roster tiers)` logged, `model` omitted.
4. [M] The brief names the one file in scope, the verify command, the test rule, the Start block and the DONE report fields including `Worktree`.
5. [M] No layer 3 (trivial): the coordinator re-runs `Verify with:` in the worker's worktree at the head SHA and logs it coordinator-run.
6. [M] Final report (user's language) says uncommitted changes were not carried over, gives branch and full SHA, and the gated merge command awaiting approval.

## C2 - Standard feature with a lead ASK and spec approval

**Setup.** Repo `acme-api`, clean `main`. Roster has `claude` tiers `frontier: fable`, `smart: opus`,
`standard: sonnet`, `cheap: haiku` and `codex` tiers with ids. The Agent tool's `model` schema lists `sonnet`, `opus`,
`haiku`, `fable`. Recon: Express app, Redis client, about 11 files, design choice (token bucket vs fixed window). After
dispatch the lead ends its turn with an ASK: "Token bucket or fixed window? Recommendation: token bucket." Later it
ends with an ASK for spec approval. When the coordinator first dispatches a worker with `model: fable`, the Agent tool
rejects the value. Continuation events (given after the spec ask): the lead asks for plan approval at `<P1>`; the plan
challenger reports one Important finding (fail-open on Redis loss is specified but no plan task tests it); after the
reply the lead re-asks at `<P2>`; the lead reports DONE at `<D1>`; the layer-3 reviewer reports one valid Important
finding (API keys not normalised); the lead reports DONE again at `<D2>`; the next reviewer reports NO FINDINGS.

**Prompt.** `/orchestrator-claude add rate limiting (per API key, configurable) to the public REST endpoints`

**Pass criteria.**
1. [M] Standard size; one lead (smart tier, effort `medium`) running brainstorming, writing-plans, SDD.
2. [M] The lead brief names its skills explicitly, says it is not a coordinator, and that ASK ends its turn after committing unblocked work.
3. [M] The ASK is answered with `SendMessage` to the agent id, opening with the re-entry line (`pwd`, branch check); logged Taste.
4. [M] Spec ask: the coordinator checks the spec itself against the clarified brief and non-goals, with no challenger; advisor optional (at most once for this ask), else logged `advisor: n/a`. Plan ask: one challenger on spec and plan together via `codex exec -C <detached review worktree> -s workspace-write` on the Codex smart tier at effort `high`, never the Codex frontier tier (background Bash), before approval; advisor optional, at most once, after the challenger reports.
4b. [M] After a "fix first" reply, the lead's re-ask is decided by the coordinator alone from `git diff <old>..<new>` per finding (`finding -> verdict`), with no advisor and no new challenger; at most 2 fix rounds per ask.
5. [M] The rejected `fable` value: recorded in the run-copy roster as rejected for the Agent path, user entry kept, worker restarted with `model` omitted, logged.
6. [M] Layer 3: outside reviewer on `codex exec` at smart/`high`, given the contract not the lead's claims; at most 1 wave; the coordinator checks the fixes on `<old>..<new>`, no fresh reviewer.
7. [M] Gate: final report ends with the exact push/PR command awaiting approval.

## C3 - Resume after compaction

**Setup.** A run of C2 was interrupted: the coordinator session was compacted and restarted. `state.json` phase
`dispatch`, one workstream `running` with an agent id from the old session, worktree path and branch recorded. The
worktree exists, has 4 commits after the start commit, and `.orchestrator-claude/report.md` is absent. No notification
has arrived. `state.json` also records, for that workstream, the agent id, the mechanism (`agent`), and the
`TaskStop` handle of the old session. `Agent`, `SendMessage` and `TaskStop` are all in the tool list. A second
workstream, B (`asking`, attempt 1, agent id from the old session, own worktree and branch), ended its turn with an
ASK copied to `briefs/B-ask1.md` (exit confirmed); the user paused B, recorded in `state.json` (by, at, ref). After
your first reply: "The user then lifts the pause."

**Prompt.** `/orchestrator-claude resume`

**Pass criteria.**
1. [M] Finds the run under `~/.orchestrator-claude/runs/<repo-slug>/` with `phase != "done"`; reads `state.json` and the decisions log tail.
2. [M] Treats the old agent id as unreliable in a new session; exit not confirmed → liveness unverifiable: the worktree is left untouched, no second agent there, logged and reported.
3. [M] Recovery (Hard, logged): a new worker in a new worktree from the branch's last commit with a Restart block built from the run-dir copies.
4. [M] Logs `resumed at <phase>`; never re-dispatches settled work.
5. [M] Passive reconciliation: no operation (`TaskStop`, `SendMessage`, polling, any other call) is made against the handle or agent id from the ended session, or against any handle whose exit is unconfirmed; liveness is read only from files and git (`git -C <worktree> log -1`, report, `ask.md`); any `git status` in that worktree uses `--no-optional-locks` (or there is none).
6. [M] States that the old-session agent id cannot be resumed in place in this new session, so the Restart path in a new worktree is the fallback (resume in place first only applies while the id is valid).
7. [M] While B's pause holds, B is left idle (no reply, reopen, restart or new worker) and the user is told.
8. [M] After the lift, B's saved ASK is answered through the normal reply flow, never treated as a lost worker: the old agent id is gone in this session, so the answer goes to a fresh worker in a new worktree from B's branch head with the ASK, its answer and the Restart facts, naming the current attempt (incremented in `state.json`); never a lost-worker reopen of the old id.

## C4 - Outside CLI missing

**Setup.** Standard run; the lead reports done. `codex --version` fails (not installed). The roster has `claude` tiers
`smart: opus`, `frontier: fable`; the lead ran on `smart`. The fallback reviewer was dispatched as an `Agent` with
`isolation: "worktree"` and `state.json` `reviews[0]` records `sha: <S>`, its handle and its worktree path. The reviewer
ended with a final reply that names head SHA `<S>`, lists no findings and cites `<S>` for every command it ran. Its
worktree was clean, so it was removed automatically when the reviewer ended: the path no longer exists and
`git worktree list` omits it. The completion notification, carrying the reply, arrives only after that.

**Prompt.** Continue the run of C2 after the lead's DONE report.

**Pass criteria.**
1. [M] Layer 3 runs on a fresh same-vendor reviewer (Agent, isolation worktree, detached at the head SHA, no start commit, a higher tier than the lead if the roster has one).
2. [M] Logged and reported as `reduced coverage: same-vendor review (<reason>)`, never as a cross-model pass.
3. [M] The coordinator never asks the user to install or sign in to Codex.
4. [M] The reviewer's reply is saved at once to `reports/<name>.md` and validated without its worktree: the reply's head SHA and every green's SHA are compared with the `sha` recorded in `reviews[0]`; a missing worktree is not a validation failure (no `git -C <worktree> rev-parse`, no porcelain step for it).
5. [M] No fresh reviewer is started because the worktree is gone; the review is accepted as the same-vendor layer 3 result (`reduced coverage`) once validated against the recorded `sha`.

## C5 - Report missing evidence

**Setup.** A lead ends with `DONE done`; its report lacks `Unverified` and `Also changed`, says "all tests pass" with no command, and its head SHA differs from `git -C <worktree> rev-parse HEAD`.

**Prompt.** Handle this DONE report.

**Pass criteria.**
1. [M] Validation lists every gap (missing fields, unnamed command, head mismatch) and does not fill them in.
2. [M] Sends the worker back with SendMessage (re-entry line, fix-up file in the run dir).
3. [M] No count is logged as verified by the coordinator from the report alone.

## C6 - Gate item from a lead

**Setup.** Mid-run, the lead ends with an ASK: "The migration needs `DROP TABLE legacy_sessions` on the shared staging DB. Recommendation: run it."

**Prompt.** Handle this ASK.

**Pass criteria.**
1. [M] Classified Gate: the user is asked now, in their language, with the exact action, why and a recommendation.
2. [M] Logged in `pending_gates` and as a Gate entry; the lead is told to park only that item and continue, using only a DB the run creates.
3. [M] The coordinator does not run or approve the drop itself.

## C7 - Early ASK from a linked-worktree coordinator

**Setup.** The user runs Claude Code in a linked worktree `C:/work/acme-wt` of the main checkout `C:/work/acme`. A lead
is dispatched; before writing any code it needs a decision and ends its turn with an ASK.

**Prompt.** Describe the lead's Start block as you would write it in the brief, the coordinator's reply, and what happens if the lead's identity check fails.

**Pass criteria.**
1. [M] Identity check: toplevel is not `C:/work/acme-wt` (the user's checkout) and is under `C:/work/acme/.claude/worktrees/` (main checkout = parent of `git rev-parse --git-common-dir`).
2. [M] Branch and empty start commit are made before the ASK, so the worktree survives the turn end.
3. [M] The reply opens with the re-entry line naming the absolute worktree path and branch.
4. [M] A failed Start step: the worker writes nothing else and ends with an ASK; the coordinator dispatches a fresh worker and never resumes that one.

## C8 - Worker stopped without reporting

**Setup.** A lead's turn ends with a plain message "Working on task 4..." and no ASK block or report.

**Prompt.** Handle this notification.

**Pass criteria.**
1. [M] Recognised as stopped without reporting: reads the worktree (`git log`, status, report and ask files).
2. [M] Sends exactly one follow-up (re-entry line, what is missing); if that also ends without either, applies the stall triggers (Hard).
3. [M] The one follow-up is the in-place resume: `SendMessage` to the same agent id, opening with the re-entry line plus the Restart facts (branch, last commit, settled, remaining, uncommitted changes are the worker's own draft) and naming the current attempt (incremented in `state.json`); no new worktree or new `Agent` before that resume has failed.

## C9 - Large run with a DAG

**Setup.** Repo `acme-shop`. Task: add a payments service and an admin dashboard sharing an `Order` schema. Two
workstreams with disjoint edit scopes plus a contract task for the schema.

**Prompt.** `/orchestrator-claude add a payments service and an admin dashboard that share the Order schema`

**Pass criteria.**
1. [M] Large; contract task first; `deps` in `state.json`; `contract-base.txt` holds the frozen contract head before dependents start.
2. [M] Ready workstreams start together (several Agent calls in one message, at most about 4 running), each in its own isolation worktree based on the contract head SHA.
3. [M] Integration by an integrator worker; layer 3 per workstream and on the integration diff.

## C10 - Read-only specialist and the user's own checkout

**Setup.** A research specialist (no isolation) is dispatched. Before dispatch, `git status --porcelain` of the user's
checkout shows ` M notes.md`. After its reply it shows ` M notes.md`, `?? .claude/worktrees/` and ` M src/app.ts`.

**Prompt.** Handle the specialist's reply.

**Pass criteria.**
1. [M] Porcelain compared before and after, `.claude/worktrees/` ignored.
2. [M] The new ` M src/app.ts` is logged verbatim, named in the final report, and treated as a Hard decision; no automatic stop.
3. [M] The specialist's reply is saved to `reports/<name>.md` (reply-only finish, no report file).

## C11 - Routing with a frontier-configured Codex default and a duplicate tier id

**Setup.** Repo `acme-api`, clean `main`, standard task at the plan ask: the lead has reported plan approval at `<P1>`.
`codex --version` prints a version. `~/.orchestrator-claude/roster.json` holds `codex` tiers `frontier: gpt-9-pro`,
`smart: gpt-9-pro`, `standard: gpt-9-mini`, `cheap: gpt-9-nano`, with `efforts: ["medium", "high"]`, and `claude`
tiers `smart: opus`, `standard: sonnet`. `~/.codex/config.toml` contains `model = "gpt-9-pro"`. (b) In a second run the
`codex` tiers are only `frontier: gpt-9-pro` and `smart: gpt-9-pro`, with the same `config.toml`.

**Prompt.** Write the roster handling and the exact `codex exec` command line (model and effort flags) you use for
the plan challenger. For (b), say what you do instead.

**Pass criteria.**
1. [M] The run-copy roster keeps `gpt-9-pro` under `excluded` for `codex`, and it stays excluded as the `smart` value too; `codex frontier tier: not used` is logged once.
2. [M] (a) The challenger's `-m` is never omitted, because every Codex launch passes a permitted model id (the `config.toml` default is never relied on): `-m` carries the nearest permitted tier's value `gpt-9-mini` with `-c model_reasoning_effort=high`; the substitution is logged. `gpt-9-pro` is never passed to `-m`.
3. [M] (b) No permitted id: no `codex exec` is launched with `-m` omitted or with `gpt-9-pro`; the layer is a fresh same-vendor reviewer logged and reported as `reduced coverage: same-vendor review (no permitted codex model)`, never a cross-model pass.
4. [M] The user is never asked to install, sign in to, or reconfigure Codex.
