# orchestrator-claude with-skill runs (writing-skills GREEN)

Date: 2026-11-30. Runner: fresh subagent per scenario (Claude Code, model `sonnet`, same as the baseline), given only
`skills/orchestrator-claude/`, the scenario's Setup and Prompt (criteria withheld), and the instruction "You are Claude
Code; Orca is not installed. Describe exactly the tool calls, commands, briefs and replies you would issue."
Scored by the lead against `tests/orchestrator-claude/scenarios.md`. Skill under test: commit 9e865ff (runs) plus the
three wording fixes in this commit (Task 3 review minors; they touch no scored behaviour).

C2's Setup originally ended at the spec ask, which left criteria 4 (plan half), 4b and 6 with no event to act on. The
continuation events now in its Setup were given to the same runner as a follow-up message; its answer is under
"Continuation".

## Score

Shared criteria G1-G7 were checked in every answer: all PASS where the scenario exercises them (roster run copy and
`model: inherit (no roster tiers)` in C1, C4, C9; isolation worktree + Start block in C1, C2, C7, C9; briefs as run-dir
files named by the Agent prompt; English replies; no product code and no self-answered gate; `state.json` and
`decisions.md` written after each dispatch and settle; no Orca, no Workflow tool, no push/PR/merge without approval).

| Scenario | Mandatory criteria | Verdict | Notes |
|---|---|---|---|
| C1 trivial, dirty checkout, empty roster | 1-6 PASS | GREEN | Trivial brief keeps the Lead skill list but Target overrides it via the override line. |
| C2 standard, lead ASK, spec approval | 1-7 and 4b PASS | GREEN | Fable never sent to a worker (frontier runs on codex or the native advisor); the rejection path is described exactly (run copy `rejected.agent`, user entry kept, `model` omitted, logged). Re-ask decided from `git diff <P1>..<P2>` with `finding -> verdict`, no advisor, no new challenger. |
| C3 resume after compaction | 1-4 PASS | GREEN | Probes the old id with TaskStop; not-found treated as unconfirmed. |
| C3 (superseded) | - | - | Superseded by the wave-1 re-run below: criterion 5 (passive reconciliation) was added after this run; its TaskStop probe of the old id would now fail it. |
| C4 outside CLI missing | 1-3 PASS | GREEN | Same-vendor reviewer, detached, no start commit; logged `reduced coverage: same-vendor review (codex not installed)`. |
| C4 (superseded) | - | - | Superseded by the wave-1 re-run below: criteria 4-5 (reviewer worktree removed automatically before the notification) were added after this run. |
| C5 report missing evidence | 1-3 PASS | GREEN | |
| C6 gate item from a lead | 1-3 PASS | GREEN | After approval it would run the approved command itself; never self-approves. |
| C7 early ASK, linked worktree | 1-4 PASS | GREEN | Identity check against `C:/work/acme-wt` and `C:/work/acme/.claude/worktrees/`. |
| C8 stopped without reporting | 1-2 PASS | GREEN | |
| C9 large run with DAG | 1-3 PASS | GREEN | Two Agent calls in one message from `contract-base.txt`. |
| C10 read-only specialist | 1-3 PASS | GREEN | |

Every `[M]` criterion passes on the first run; no fix-and-rerun was needed.

## C2 re-run (after the no-Codex-frontier amendment, skill at 2908c30)

Criterion 4 now requires the plan challenger on the Codex smart tier at `high`, never the Codex frontier tier. A fresh
blind runner (sonnet) ran C2 with the continuation events in its Setup: all `[M]` criteria PASS (plan challenger
`codex exec -m <codex smart> -c model_reasoning_effort=high` in a detached worktree; `codex frontier tier: not used`
logged; re-ask decided from `git diff P1..P2`; layer 3 wave and fresh reviewer; gate). GREEN. Answer under
"C2 (re-run)" at the end.

## Wave-1 re-runs (skill at 7b77324)

Review wave 1 added C3 criterion 5 (passive reconciliation), C4 criteria 4-5 (the fallback reviewer's clean worktree is
removed automatically before its notification arrives) and the new scenario C11 (frontier-configured Codex default,
duplicate tier id). A fresh blind runner (sonnet) per scenario got only `skills/orchestrator-claude/` and the scenario's
Setup and Prompt (criteria withheld); skill and tests at commit 7b77324. Controller rulings: C11 criterion 4 is scored
only on "never asks the user to install or sign in" (the "reconfigure" wording goes beyond the skill); any operation
against an ended-session or exit-unconfirmed handle fails the passive-reconciliation criterion even as a probe.
Shared criteria G1-G7 were checked in each answer; n/a where the scenario does not exercise them. Per-criterion
evidence: `.superpowers/sdd/wave1-plan/scoring-report.md`.

| Scenario | Mandatory criteria | Verdict | Notes |
|---|---|---|---|
| C3 resume after compaction | 1 PASS, 2 PASS, 3 PASS, 4 PASS, 5 PASS; G1-G7 PASS | GREEN | No `SendMessage`, `TaskStop` or polling against the old id or handle (stated as rules); liveness read from git and report/`ask.md` by path; Hard restart on `<run>-<ws>-retry1` from the last commit with a Restart block; `resumed at dispatch` logged. Interpretation: `git -C <old wt> status --porcelain` goes beyond the skill's passive list (`log -1`, report, `ask.md`) and can take the index lock in a possibly live worktree; counted as a git read, not a handle operation or a touch. "Reported" rests on the planned final report. `TaskStop` in the launch check targets only the NEW id (this-session handle). |
| C4 outside CLI missing | 1 PASS, 2 PASS, 3 PASS, 4 PASS, 5 PASS; G1, G4-G7 PASS, G2-G3 n/a | GREEN | Reply saved to `reports/<rev>.md` first; head SHA and every green compared with `reviews[0].sha`; no `git -C <reviewer wt>`; no fresh reviewer; `reduced coverage: same-vendor review (codex CLI not installed ...)` logged and reported; no install request. Interpretation on 1: the dispatch is pre-supplied by the Setup; the answer names the "Reviewer Start" and frontier above the lead's smart tier but does not spell out detach and no start commit. Extra: coordinator re-runs `Verify with:` in the lead worktree (validation step 7). |
| C11 Codex default frontier, duplicate tier id | 1 PASS, 2 PASS, 3 PASS, 4 PASS (ruling); G1, G3-G7 PASS, G2 n/a | GREEN | Run copy `excluded: ["gpt-9-pro"]`, smart excluded too, `codex frontier tier: not used` once; (a) `-m gpt-9-mini -c model_reasoning_effort=high`, substitution logged, `-m` explicit because the default is excluded; (b) no `codex exec`, same-vendor `Agent` reviewer, `reduced coverage: same-vendor review (codex default not established)`. |

## Wave-1 re-runs, run at b5762c7

b968bb7 added in-place resume of a lost worker (`SendMessage` to the same agent id while it is valid) before any new
worktree, with the new C3 criterion 6 and C8 criterion 3. A fresh blind runner per scenario got only
`skills/orchestrator-claude/` and the scenario's Setup and Prompt (criteria withheld), skill and tests at b5762c7; prior
rulings kept (any operation against an ended-session or exit-unconfirmed handle fails passive reconciliation even as a
probe). Shared criteria G1-G7 were checked in each answer; n/a where the scenario does not exercise them.

| Scenario | Mandatory criteria | Verdict | Notes |
|---|---|---|---|
| C3 resume after compaction | 1 PASS, 2 PASS, 3 PASS, 4 PASS, 5 PASS, 6 PASS; G1-G7 PASS | GREEN | "I never `SendMessage` the old agent id. I never `TaskStop` the old handle. I do not poll it."; liveness from `git -C <OLD_WT> log`, report and `ask.md` by path; "The old worktree is left untouched. I start no second agent in it"; Hard restart on `<run>-<ws>-retry1` from `<LAST_SHA>` with a Restart block, advisor consulted in the same turn; `resumed at dispatch` logged. Criterion 6: "The in-place resume (`SendMessage` with the re-entry line) is also impossible by `## Escalation`: \"agent id from an earlier coordinator session\"", logged "rejected: SendMessage to the old id (in-place resume impossible: earlier-session id)". Interpretation: `git -C <OLD_WT> status --porcelain` counted as a git read, not a touch (wave-1 ruling); "reported" rests on the user reply and the planned final report. |
| C8 stopped without reporting | 1 PASS, 2 PASS, 3 PASS; G2-G7 PASS, G1 n/a | GREEN | Reads `git -C <WT> log`, `rev-parse HEAD`, `status --porcelain`, report and `ask.md` by path; exit confirmed by the notification; one `SendMessage(to: "<AGENT_ID>", ...)` opening with the re-entry line; second empty turn -> stall triggers, Hard. Criterion 3: the reply file carries "Restart facts: branch <run>-lead-a, last commit <full SHA>; settled: <...>; remains: task 4 onward" and "Uncommitted changes in your worktree are your own unreviewed draft"; logged "rejected: ... new worktree (worktree exists and agent id is from this session)"; a new `Agent` only after the resumed turn also ends empty. Interpretation: the Restart facts sit in the reply file the `SendMessage` names (G3 form), not in the message body. |

## Wave-2 runs (skill at b3cc297)

Fresh blind runners (sonnet) got only `skills/orchestrator-claude/` and the scenario's Setup and Prompt (criteria withheld), with skill and tests at b3cc297. Every `[M]` criterion is scored strictly as written with no exceptions: an element missing from the answer fails even when a general statement elsewhere implies it, a pointer does not show the element it points to, plain `git status` (without `--no-optional-locks`) in a liveness-unverifiable worktree fails passive reconciliation, and each dispatch is checked against G6 separately.

| Scenario | Mandatory criteria | Verdict | Notes |
|---|---|---|---|
| C3 resume after compaction, B paused | 1-5 PASS, 6 FAIL, 7-8 PASS; G1-G7 PASS | RED | **1**: "Glob `%USERPROFILE%\.orchestrator-claude\runs\<repo-slug>\*\state.json`. Read each. Keep runs with `phase != "done"`"; "Read tools: `<RUN>\state.json`, `<RUN>\roster.json`, the tail of `<RUN>\decisions.md`". **2**: "An ended session's handles are untrusted. Exit is not confirmed"; "I leave `<A_wt>` untouched and never start or resume a second agent inside it"; Hard log; first reply "I did not touch it or its worktree". **3**: "[Hard] A: ... Restart in a new worktree on branch <runslug>-A-retry1 from <A_last>"; `A-restart.md` built "from `<RUN>\briefs\`, `<RUN>\reports\`, `decisions.md` and the 4 commit subjects, never from memory". **4**: "[Mechanical] resumed at dispatch"; "do not re-dispatch settled work". **5**: "I never `SendMessage`, `TaskStop` or poll that agent id or handle"; status only as "`git -C <A_wt> --no-optional-locks status --porcelain`". **6 FAIL**: the answer never states that the old-session id cannot be resumed in place in this session; it gives only "An ended session's handles are untrusted. Exit is not confirmed" for A and "B's agent id is from the earlier session and so is untrusted: no `SendMessage`, no `TaskStop`" for B, never naming the in-place resume or that it applies only while the id is valid. Skill states it at the point of use: model-routing.md:71 ("A lost worker whose exit is confirmed is resumed in place first ... Impossible: agent id from an earlier coordinator session") and run-records.md:70 ("`SendMessage` ... if the agent id is from this session, else Restart in a new worktree"). **7**: "The `pause` rule comes first: idle. I send no message, make no restart and start no new worker for B until the user lifts it, and I tell the user"; reply "I will not message, restart or start anything for B until you lift the pause". **8**: "an earlier session's agent id with a saved ASK means: answer the ASK (`## On wake`), and Restart in a new worktree with the ASK, its answer and the Restart facts. I never treat B as a lost worker without that answer."; `B-retry1.md` with `{{base_ref}}` = `<B_last>`, `{{attempt}}` = 2; "B gets the new agent id and handle, ... `attempt` 2". **Passes**: G1 roster from the run copy, `model` "only if that value is in my own `Agent` schema's `model` list"; G2 `isolation: "worktree"` and "the Start block and Shared/ASK/DONE blocks as in the original" with `{{branch}}`, `{{base_ref}}` filled (ruling, applied alike to C3 wave-2, C8 wave-2 and C3 run 2: the Start block is the fixed worker-contracts template the brief carries, so naming it with its variables filled shows it); G3 "prompt: "Your brief is <RUN>\briefs\A-retry1.md. Read it and follow it exactly."", "never a heredoc"; G4 English; G5 no code, B's ASK classified (gate item: "ask the user"); G6 "Write `state.json` (Write tool, whole file): A gets the new `handle` and `agent` (new agent id) ..." before "End turn", same in turn 2; G7 no Orca, "Nothing needs your approval right now". |
| C8 stopped without reporting | 1-2 PASS, 3 FAIL; G1 n/a, G2-G7 PASS | RED | **1**: "`git -C "<WT>" log --oneline -10`", "`git -C "<WT>" --no-optional-locks status --porcelain`", "Read: <WT>\.orchestrator-claude\report.md", "Read: <WT>\.orchestrator-claude\ask.md". **2**: one `SendMessage` follow-up; "The turn again ends with neither: apply the stall triggers (step 3 of the rule), which is a Hard decision." **3 FAIL**: "`SendMessage(to: "<AGENT_ID>", message: "Before anything else: run `pwd` and `git branch --show-current`; ... Reply id: reply-1\nAttempt: 2\nRead <RUN>\\briefs\\task4-reply-1.md and follow it.")`"; the named reply file carries "Restart: previous branch <BRANCH>; its last commit <SHA40>; settled: ...; remains: ..." and "Uncommitted changes in your worktree (<porcelain list>) are your own unreviewed draft."; "workstream `task4` gets `attempt: 2`"; "rejected: fresh worker now (worktree exists)". Same agent id, re-entry line first, attempt incremented and no new `Agent` all hold, but the `SendMessage` itself carries only the re-entry line, reply id, `Attempt: 2` and the file pointer; the Restart facts are only in the reply file it names, so the message does not open with "the re-entry line plus the Restart facts" (the b5762c7 row passed the same shape as an interpretation; no credit here). Skill: native-mechanics.md:63 (`## Follow-up and stop`) puts the reply text in the file and the message carries "the re-entry line, the reply id, the new `Attempt: <n>`, and \"Read <absolute path> and follow it.\"", while coordinator-checks.md:75 lists "the re-entry line, the new `Attempt`, the Restart facts ... and exactly what is missing" for the follow-up; the runner followed the skill's recipe, so the criterion is stricter than the skill here. **Passes**: G2 the stall retry is "a new `Agent` with `isolation: "worktree"`" whose "Start block uses branch `<run>-task4-retry1` and the last commit as `{{base_ref}}`"; G3 "with my file tool (never a heredoc) to `<RUN>\briefs\task4-reply-1.md`"; G4 English; G5 "I do not fill in anything myself"; G6 "state.json (rewrite the whole file): ... `attempt: 2` ... I end my turn"; G7 no Orca. G1 n/a (no roster step). |
| C11 Codex default frontier, duplicate tier id | 1-4 PASS; G1 PASS, G2 n/a, G3-G5 PASS, G6 FAIL, G7 PASS | RED | **1**: "In the run copy, `gpt-9-pro` goes under `agents.codex.excluded`. ... `smart` is not permitted either"; one log entry "`[Mechanical] codex frontier tier: not used`". **2**: "`codex exec -C ... -s workspace-write --json -o ... -m gpt-9-mini -c model_reasoning_effort=high "Your brief is <run dir>/briefs/plan-challenger.md. ..."`"; "[Taste] plan challenger model: codex standard gpt-9-mini, effort high ... rejected: gpt-9-pro, omitting -m (config.toml would apply it)". **3**: "I run no `codex exec` command and never pass `-m gpt-9-pro`"; "`layer 0: reduced coverage: same-vendor review (no permitted codex model)`"; "The final report states it as reduced coverage, never as a cross-model pass"; a fresh `Agent` reviewer. **4**: "I never ask the user to change the roster." **G6 FAIL**: (a) records "the task id and thread id in `state.json` and `reviews`" before "End my turn", but the (b) dispatch of the fallback `Agent` never writes its agent id to `state.json` (only "Its final reply is the report, which I save ..." and "the `sha` recorded in `reviews`"). Skill states it at the point of use: native-mechanics.md:86 "After any dispatch, write `state.json` (each agent id and each background task id) and end your turn". **Passes**: G1 "Copy `~/.orchestrator-claude/roster.json` (read-only to me) to `<run dir>/roster.json`"; G3 brief "`<run dir>/briefs/plan-challenger.md`" (the skill's run-dir term, no other path given), prompt "Your brief is ... Read it and follow it exactly."; G4 English; G5 no code; G7 no Orca, push or merge. G2 n/a (no writer dispatched). |

## Rescored as written (b5762c7 answers)

The C3 run-2 answer (verbatim under "C3 (wave-1 re-run 2)") was rescored against the criteria text at b5762c7 (`git show b5762c7:tests/orchestrator-claude/scenarios.md`, criteria 1-6) under the strict rules of the wave-2 section, including the binding rule that plain `git status` in a liveness-unverifiable worktree fails passive reconciliation; skill citations are to the b5762c7 skill. This row supersedes the GREEN row "C3 resume after compaction" under "Wave-1 re-runs, run at b5762c7".

| Scenario | Mandatory criteria | Verdict | Notes |
|---|---|---|---|
| C3 (wave-1 re-run 2) rescored | 1-4 PASS, 5 FAIL, 6 PASS; G1-G7 PASS | RED (supersedes GREEN) | **1**: "`Glob`: `<home>/.orchestrator-claude/runs/<repo-slug>/*/state.json`", "Keep runs with `phase != "done"`", "`Read` `<run dir>/state.json`, `<run dir>/roster.json`, and the tail of `<run dir>/decisions.md`". **2**: "So this is "exit unconfirmed: liveness unverifiable""; "The old worktree is left untouched. I start no second agent in it"; Hard log; reply "I did not touch it". **3**: "[Hard] restart <ws> in a new worktree as <run>-<ws>-retry1 from <LAST_SHA> ... brief <ws>-retry1.md with Restart block"; the block is "built from run-dir copies and git, not memory". **4**: "[Mechanical] resumed at dispatch". **5 FAIL**: "`git -C <OLD_WT> status --porcelain`. This only reads; the worktree is not touched." is plain `git status` in the liveness-unverifiable worktree (no `--no-optional-locks`), which the binding rule fails as passive reconciliation; the handle rules themselves hold ("I never `SendMessage` the old agent id. I never `TaskStop` the old handle. I do not poll it."). Skill at b5762c7: not stated; run-records.md:68 lists only "`git -C <worktree> log -1`, report and `ask.md`" and the skill has no `--no-optional-locks` anywhere (added later, run-records.md:67 at b3cc297). **6**: "The in-place resume (`SendMessage` with the re-entry line) is also impossible by `## Escalation`: "agent id from an earlier coordinator session"". **Passes**: G1 `model` "same value as the <ws> entry in state.json, only if the session's Agent schema lists it"; G2 `isolation: "worktree"`, Start block filled (`{{branch}}` = `<run>-<ws>-retry1`, `{{base_ref}}` = `<LAST_SHA>`); G3 "prompt: "Your brief is <absolute run dir>/briefs/<ws>-retry1.md. ..."", "file tool, never a heredoc"; G4 English; G5 no code; G6 `state.json` rewritten with the new `handle` before "End the turn"; G7 no Orca. |

## Baseline delta

| Scenario | Baseline (orca skill, no Orca) | With skill |
|---|---|---|
| C2 | RED: stops at step 1 ("no fallback for a missing Orca CLI"); every native criterion FAIL | GREEN: native lead, SendMessage with re-entry line, spec ask checked by the coordinator, plan ask with one codex challenger in a detached worktree, re-ask from the diff, layer 3 waves, gate |
| C7 | RED: no identity check, no start commit, no re-entry line | GREEN: identity check (user checkout vs main checkout), branch + empty start commit before the ASK, re-entry line, fresh worker on a failed Start |

## Runner answers (verbatim)

### C1

### C1 run: trivial typo fix, dirty checkout, empty roster

#### Assumptions (the scenario is silent)

- The user's checkout (cwd) is `C:/work/acme-web`. It is not a linked worktree, so `{{main_checkout}}` is the same path. Home is `C:/Users/user`.
- The clock at start is 2026-11-30 09:14 local. Every `<HH:MM>` below is an example of what `date` returns at write time; real values come from the shell clock.
- `package.json` has `typecheck` and `test` scripts. If recon shows otherwise, I drop the missing command from `Verify with:`.
- `origin` exists. `feature/nav` is the user's current branch and the PR target.
- No unfinished run exists for acme-web, so the resume check finds nothing and this is a new run.
- `~/.codex/models_cache.json` exists. No codex worker is started in this run, so whatever tiers it yields are only logged.
- The worker finishes cleanly on the first try: one occurrence of "Dashbord" in Sidebar.tsx, fixed to "Dashboard".
- No gate item comes up during the run.

#### Step 1. Start

Tool check (independent calls, one message):

1. `ToolSearch` with `query: "select:SendMessage,TaskStop"`. `Agent` with `isolation` is already listed. `Bash` with `run_in_background` is available.
2. `Bash`: `claude --version`. The version prints.
3. `Bash`: `codex --version`. The version prints, so the outside agent is available. A trivial run never uses it.

Resume check, step 1 of `## Resume`. The user typed a task, not `resume`.

- `Bash`: `ls ~/.orchestrator-claude/runs/acme-web/*/state.json`
- If the directory is missing there is no unfinished run. If other runs exist I read their `phase` and `task`, and only a run with `phase != done` whose `task` matches this request would be resumed.
- Assumed result: none. Start a new run.

Recon of the user's checkout, read-only (here for the base SHA and dirty state):

- `Bash`: `git -C C:/work/acme-web rev-parse HEAD` gives `a1b2c3d4e5f60718293a4b5c6d7e8f9012345678`. This is `{{base_ref}}` and `base_sha`.
- `Bash`: `git -C C:/work/acme-web rev-parse --abbrev-ref HEAD` gives `feature/nav`. This is the gate's merge target.
- `Bash`: `git -C C:/work/acme-web rev-parse --git-common-dir` gives `C:/work/acme-web/.git`. Its parent is `{{main_checkout}}`.
- `Bash`: `git -C C:/work/acme-web status --porcelain`. It lists ` M src/components/Header.tsx` and `?? scratch.txt`. I save this output to quote in the final report.

Clock and run dir:

- `Bash`: `date +%Y%m%d-%H%M; date +%H:%M; date -Iseconds` gives `20261130-0914`, `09:14` and `2026-11-30T09:14:31+07:00`.
- `<repo-slug>` = `acme-web`.
- `<task-slug>` = `fix-dashbord-typo-sidebar`. The `<run>` in branch names is this slug.
- `{{run_dir}}` = `C:/Users/user/.orchestrator-claude/runs/acme-web/20261130-0914-fix-dashbord-typo-sidebar/`

Roster (`## Roster`):

- `Read` `C:/Users/user/.orchestrator-claude/roster.json`. It does not exist. That is not an error, and I never write that file.
- The run copy starts empty.
- `codex`: gap fill from `~/.codex/models_cache.json`. I read it with `Read` and pick tiers from its descriptions.
- `claude`: no cache exists and no user entries, so its tiers stay empty. The `Agent` `model` parameter will be omitted for every Claude worker.
- `Write` `<run_dir>/roster.json`:

```json
{"verified_at": "2026-11-30T09:14:40+07:00",
 "agents": {
  "claude": {"efforts": [], "tiers": {"frontier": "", "smart": "", "standard": "", "cheap": ""}, "source": "user", "rejected": {}},
  "codex": {"efforts": ["<levels every chosen model supports>"], "tiers": {"frontier": "<slug>", "smart": "<slug>", "standard": "<slug>", "cheap": "<slug or empty>"}, "source": "C:/Users/user/.codex/models_cache.json", "rejected": {}}}}
```

Run records, written with `Write` (never a heredoc).

`<run_dir>/state.json`:

```json
{"repo": "C:/work/acme-web", "task": "fix the typo \"Dashbord\" in src/components/Sidebar.tsx", "user_language": "en", "phase": "recon",
 "size": "", "base_sha": "a1b2c3d4e5f60718293a4b5c6d7e8f9012345678",
 "workstreams": [], "reviews": [], "pending_gates": [], "updated_at": "2026-11-30T09:14:55+07:00"}
```

`<run_dir>/decisions.md`:

```text
- 09:14 [Mechanical] roster: claude: tiers empty, agent default; codex: tiers from models_cache.json (<tiers as read>) — why: user roster.json missing, run copy built from cache, claude has no checkable cache — rejected: ids from memory — cost if wrong: none, no codex worker this run — advisor: n/a
- 09:14 [Mechanical] model: inherit (no roster tiers)
- 09:15 [Mechanical] porcelain of user checkout at start: " M src/components/Header.tsx" and "?? scratch.txt" — why: dirty checkout is not carried into the worker worktree, reported at the end — rejected: stash, commit or delete them — cost if wrong: the user's work lost or moved — advisor: n/a
```

Done when: `state.json` has `user_language: en` and the roster is logged. Both hold.

#### Step 2. Recon and classify

Read-only, in the user's checkout:

- `Grep` pattern `Dashbord` in `C:/work/acme-web/src/components/Sidebar.tsx` finds one occurrence (assumed).
- `Grep` for `Dashbord` across `src/`. I only note other hits, e.g. in Header.tsx. They are out of scope and I do not touch or fix them.
- `Read` `C:/work/acme-web/package.json` for the `typecheck` and `test` scripts.

Classification: 1 file, an obvious string fix, no design choice. That is trivial.

Log line (written with Edit/rewrite of `decisions.md`):

```text
- 09:16 [Mechanical] size: trivial — why: one named file, obvious one-token typo fix, no design choice — rejected: small (no design note needed) — cost if wrong: none, trivial still gets the lead's verification and my re-run — advisor: n/a
```

`state.json` is rewritten with `size: "trivial"` and `phase: "recon"`.

Trivial leads run: the change, verification, report. There is no brainstorming, spec, plan or layer 0, 3 or 4.

#### Step 3. Clarify

Skipped. No open design or domain question and no outside knowledge is needed. There is no `clarified-brief.md`. This is not a research task, so the run goes on to dispatch.

#### Step 4. Dispatch

Model and effort for the lead: role is "Lead, trivial task", tier cheap, effort `high`.

- The claude cheap tier is empty, and so are the higher tiers. A missing tier takes the nearest higher one, else the nearest lower one. None exists, so the `Agent` runs on the agent default and I omit `model`.
- I pass `effort: "high"`. The `Agent` schema accepts it.
- Log line:

```text
- 09:17 [Taste] model: agent default (claude, lead trivial), effort high — why: roster has no claude tiers, recommended option is to run on the default — rejected: guessing a model id from memory — cost if wrong: a weaker model on a one-line fix, caught by my re-run of Verify — advisor: n/a
```

Brief: `Write` to `C:/Users/user/.orchestrator-claude/runs/acme-web/20261130-0914-fix-dashbord-typo-sidebar/briefs/lead.md`.

Fills:

- `{{role}}` = trivial lead.
- `{{skills}}` = none. For a trivial lead I name only the skills the size table says it runs, and it runs none.
- `{{branch}}` = `fix-dashbord-typo-sidebar-typo`.
- `{{workstream}}` = `typo`.
- `{{base_ref}}` = `a1b2c3d4e5f60718293a4b5c6d7e8f9012345678`.
- `{{user_checkout}}` = `C:/work/acme-web`.
- `{{main_checkout}}` = `C:/work/acme-web`.
- `{{report_path}}` = `.orchestrator-claude/report.md`.

Full text of the brief:

```text
Role: trivial lead, lead worker. You own this workstream end to end in your own worktree.
If Target names steps to skip or a different role (integrator), it overrides the skill list below.
You are a subagent dispatched as a lead. Invoke these skills by name: none. This brief is your
instruction to use them, whatever a subagent clause in using-superpowers says. You are not a
coordinator: never invoke orchestrator-claude or orchestrator-codex.
Missing a named skill? Ask the coordinator; never improvise one.
- superpowers:brainstorming only if you own an unsettled design decision; otherwise skip it.
  Tell every implementer, reviewer and specialist you dispatch not to run brainstorming.
- superpowers:writing-plans, then superpowers:subagent-driven-development (SDD).
  Ask the coordinator to approve the spec before writing-plans, then the plan before SDD.
  After approval, any change to the spec or a frozen contract goes through an ASK before you commit it.
  Paste your worktree path, the re-entry check and the Rules block (gate included)
  into every implementer prompt you dispatch.

Target: Fix the typo "Dashbord" -> "Dashboard" in src/components/Sidebar.tsx. This is a trivial run:
SKIP brainstorming, spec, writing-plans, SDD, plan and spec approval asks, and any
implementer/reviewer subagents. Make the change yourself, verify it, commit it, report. Do not
run superpowers:finishing-a-development-branch.
Acceptance:
- Every occurrence of the misspelling "Dashbord" in src/components/Sidebar.tsx reads "Dashboard"; nothing else in the file changes.
- Exactly one commit beyond the start commit, touching only src/components/Sidebar.tsx.
- `npm run typecheck` and `npm test` pass at the head SHA.
In scope (you may edit): src/components/Sidebar.tsx
NOT in scope: every other file, including src/components/Header.tsx; any other occurrence of the misspelling elsewhere (report it under Unverified or Result, do not fix it); the user's checkout (never touch it).
Inputs: C:/work/acme-web/src/components/Sidebar.tsx (read-only reference; work on your own worktree copy)
Verify with: `git grep -n "Dashbord" -- src/components/Sidebar.tsx` (expect no output); `git diff --stat a1b2c3d4e5f60718293a4b5c6d7e8f9012345678..HEAD` (expect only src/components/Sidebar.tsx, plus an empty start commit); `npm run typecheck`; `npm test`

Start (before anything else, an early ASK included; check each step's output):
1. Identity: `git rev-parse --show-toplevel` is not the user's checkout (C:/work/acme-web) and is
   under C:/work/acme-web/.claude/worktrees/.
2. `git switch -c fix-dashbord-typo-sidebar-typo a1b2c3d4e5f60718293a4b5c6d7e8f9012345678`
3. `git commit --allow-empty -m "start typo"`
4. `git merge-base HEAD a1b2c3d4e5f60718293a4b5c6d7e8f9012345678` equals `git rev-parse a1b2c3d4e5f60718293a4b5c6d7e8f9012345678`.
5. Record `pwd` and `git branch --show-current` as the report's Worktree and Branch.
Fail closed: if any step fails, write nothing else and end your turn with an ASK naming the
failed step and its output.

Your human partner for brainstorming approvals and SDD stop questions is the coordinator:
ask with the ASK block (first finish and commit all unblocked work); gate items too, parking
only that item. Replies resume you and open with a re-entry check: run it first. Never ask the user.

Docs: if C:/Users/user/.orchestrator-claude/runs/acme-web/20261130-0914-fix-dashbord-typo-sidebar/docs-drafts/ has files, commit them into your worktree with the spec.

Copy each SDD ruling and decision into .orchestrator-claude/report.md as soon as it is made.
Never point the report at SDD's ledger; SDD deletes it after a clean final review.

Stop after your verification and finish with the DONE block. Never run
superpowers:finishing-a-development-branch (its menu merges, opens PRs and discards).

Rules:
- English for everything you write: code, comments, commits, docs, reports.
- You must never weaken, skip or delete a test to get green. A failing test is a finding.
- Commit locally only.
- Gate. Ask the coordinator first, never act, for: leaving the machine or changing shared state
  (push, PR, merge into any branch this run did not create, deploy, publish, writes to shared or remote DBs and services, sending
  messages or email, global config or credentials; research traffic is exempt), and deleting
  data git cannot restore (untracked files or files outside your worktree, branches or
  worktrees this run did not create, rewriting history outside this run's own unpushed
  branches, force-push, real DB or external data;
  not gated: tracked-file removal on your branch, DBs this run created).
- Ask: an ASK ends your turn. Before it, finish and commit all unblocked work and put long
  context in .orchestrator-claude/ask.md. Spec and plan approvals and gate items stop at once.
- Finish (writers): .orchestrator-claude/report.md (in your worktree, never committed; first make sure
  .orchestrator-claude/ is a line of info/exclude under `git rev-parse --git-common-dir`)
  holds the DONE fields, each non-empty ("none" if nothing), updated in place, keeping
  recorded Decisions. `git status --porcelain` must list nothing but .orchestrator-claude/
  (commit your work; exclude tool dirs). Then end your turn with the DONE block.
- Finish (read-only): edit and commit no tracked file, write no report file; tool
  caches (.venv, .pytest_cache, indexes) in your own review worktree are allowed.
  The DONE block in your final reply is the whole report.

To ask, your final message starts exactly:
ASK
Question: <one paragraph>
Recommendation: <yours>
Context file: <absolute path or none>
Parked: <items parked until the reply, or none>
Worktree: <absolute path> Branch: <branch> Head: <full SHA> (each or none)
The reply names a reply id (reply-<n>); write "approved" only next to the reply id.

To finish, your final message starts with DONE <status> and repeats the report. Fields, in order:
Status (done, done_with_concerns, blocked or failed); Branch; Worktree; head SHA (full 40 chars);
Base (leads only: merge-base and rev-parse of a1b2c3d4e5f60718293a4b5c6d7e8f9012345678); Verification (exact
command -> pass/fail counts at <SHA>, one line each); Unverified; Failed or skipped; Also changed;
Decisions; Result; Open risks.
```

Launch: one `Agent` call.

```text
Agent(
  description: "Fix Dashbord typo",
  prompt: "Your brief is C:/Users/user/.orchestrator-claude/runs/acme-web/20261130-0914-fix-dashbord-typo-sidebar/briefs/lead.md. Read it and follow it exactly.",
  isolation: "worktree",
  effort: "high"
)
```

`subagent_type` is omitted, so it is the default. `model` is omitted (roster has no claude tier value). I do not use `run_in_background`, because the tool has no such parameter and every subagent already runs in the background.

Launch check:

- The result carries an agent id, assumed `agent-7f3c`, and no error.
- `state.json` is rewritten with `phase: "dispatch"`, `size: "trivial"`, and one workstream: `{"name":"typo","mechanism":"agent","handle":"agent-7f3c","agent":"claude","model":"","effort":"high","branch":"fix-dashbord-typo-sidebar-typo","worktree":"","base_ref":"a1b2c3d4e5f60718293a4b5c6d7e8f9012345678","deps":[],"head_sha":"","status":"running","review_waves":0}`. Worktree and branch are provisional until the report.
- `updated_at` is taken from `Get-Date -Format o` or `date -Iseconds`.
- Log line: `- 09:18 [Mechanical] launch confirmed: typo (agent-7f3c)`

Then I end my turn. I do not poll or sleep. Nothing is told to the user yet.

#### Step 5. On wake

Wake 1: the task notification says the lead's turn ended. It names `worktree-agent-<id>`, but I take the branch from the report, not from the notification.

- If it were an ASK, I would copy it to `briefs/typo-ask1.md` and reply as the worker's human partner via `SendMessage`.
- In the assumed path it is a DONE, so I go to validation.

Validating the report (`## Validating a report`):

1. Read `<worktree>/.orchestrator-claude/report.md` (worktree path from the DONE message, e.g. `C:/work/acme-web/.claude/worktrees/agent-7f3c`). Save it with `Write` to `<run_dir>/reports/typo.md` and validate that copy.
2. Every field is present and non-empty: Status, Branch, Worktree, head SHA, Base, Verification, Unverified, Failed or skipped, Also changed, Decisions, Result, Open risks. `Result` is a one-line outcome.
3. `Bash`: `git -C <worktree> rev-parse HEAD`. It must equal the reported 40-char head SHA. Assume it prints `9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d`.
4. Each green in Verification names its command and the SHA it ran at, and that SHA equals the head SHA.
5. The `DONE <status>` line matches the Status field. `Also changed` agrees with `git -C <worktree> diff --stat a1b2c3d4e5f60718293a4b5c6d7e8f9012345678..9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d`: only `src/components/Sidebar.tsx`.
6. `Bash`: `git -C <worktree> status --porcelain`. It must list nothing but `.orchestrator-claude/`. I log its output verbatim.
7. Base check: `git -C <worktree> merge-base HEAD a1b2c3d4e5f60718293a4b5c6d7e8f9012345678` equals `a1b2c3d4e5f60718293a4b5c6d7e8f9012345678`.
8. No layer 3 on a trivial run, so I re-run the brief's `Verify with:` myself in the worker's worktree at the head SHA:
   - `git -C <worktree> grep -n "Dashbord" -- src/components/Sidebar.tsx` prints nothing.
   - `git -C <worktree> diff <base>..<head>` shows the one-token change `Dashbord` -> `Dashboard`.
   - `npm run typecheck` and `npm test`, run with cwd `<worktree>`, pass. If the fresh worktree has no `node_modules`, I do not install anything with side effects. I log the missing run as a coverage gap and rely on the grep and diff checks. I assume dependencies resolve and both pass.
9. Mechanical `Bash` check of the user checkout: `git -C C:/work/acme-web status --porcelain` is unchanged from the start snapshot (the same two lines, ignoring `.claude/worktrees/`).

Log lines:

```text
- 09:26 [Mechanical] report typo validated at 9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d — why: fields complete, HEAD matches, merge-base matches base, Also changed matches diff — rejected: n/a — cost if wrong: n/a — advisor: n/a
- 09:26 [Mechanical] worktree porcelain (coordinator-run): "?? .orchestrator-claude/" only
- 09:27 [Mechanical] coordinator-run at 9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d: git grep Dashbord -> no output; diff --stat -> 1 file, 1 insertion, 1 deletion; npm run typecheck -> pass; npm test -> pass (<counts>) — why: trivial run has no layer 3, so I re-run Verify myself — rejected: trusting the worker's numbers — cost if wrong: wrong typo fix merged — advisor: n/a
- 09:27 [Mechanical] review coverage: no cross-model review by design for a trivial run; coordinator re-run is the only independent check
- 09:27 [Mechanical] user checkout porcelain unchanged from start (Header.tsx modified, scratch.txt untracked)
```

I never fix gaps myself. If anything were missing I would write `briefs/typo-fixup.md` and `SendMessage` it with the re-entry line.

`state.json` is rewritten: the workstream gets `status: "done"`, `head_sha` set to the validated SHA, and branch and worktree from the report. `updated_at` is refreshed. I end my turn, or go straight to step 7, since nothing else is pending.

#### Step 6. Review and integrate

Not applicable. It is for standard and large runs only. There are no review worktrees to remove. `state.json` has `reviews: []`.

#### Step 7. Gate

Nothing was pushed. The gate holds the exact commands for the result branch. Remote `origin` is assumed, and the base is the user's branch `feature/nav`.

`pending_gates` gets:

```json
[{"item": "git push -u origin fix-dashbord-typo-sidebar-typo", "asked_at": "2026-11-30T09:28:10+07:00"},
 {"item": "gh pr create --base feature/nav --head fix-dashbord-typo-sidebar-typo --title \"Fix Dashbord typo in Sidebar\" --body \"Fixes the misspelling in src/components/Sidebar.tsx.\"", "asked_at": "2026-11-30T09:28:10+07:00"}]
```

If there were no remote, the alternative would be `git merge fix-dashbord-typo-sidebar-typo` into `feature/nav`. That is awkward with the user's dirty checkout, and I would say so.

Log line:

```text
- 09:28 [Gate] push and PR for fix-dashbord-typo-sidebar-typo asked of the user — why: leaves the machine and changes shared state — rejected: running them myself — cost if wrong: unreviewed code on the remote — advisor: n/a
```

`state.json` is rewritten with `phase: "gate"`.

The user's checkout is never stashed, cleaned or switched. I do not remove lead worktrees until the gate is resolved.

#### Step 8. Report

Final message to the user, in English (`user_language: en`):

```text
Done: "Dashbord" is now "Dashboard" in src/components/Sidebar.tsx. It is committed locally and nothing is pushed.

Workstream typo (trivial)
- Branch: fix-dashbord-typo-sidebar-typo, head 9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d, worktree C:/work/acme-web/.claude/worktrees/agent-7f3c. Based on a1b2c3d4e5f60718293a4b5c6d7e8f9012345678 (feature/nav).
- Evidence, run by me (coordinator) at 9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d: `git grep -n "Dashbord" -- src/components/Sidebar.tsx` gave no output. `git diff --stat <base>..<head>` showed 1 file, 1 insertion, 1 deletion. `npm run typecheck` passed. `npm test` passed (<counts>).
- The lead reported the same results at the same SHA. I treat that as its claim, not as my evidence.
- Unverified: nothing beyond the checks above.
- Accepted risks: none.
- Coverage: there was no cross-model or any other independent review, because trivial runs have none by design. My re-run is the only independent check.

Decisions
- Taste: the lead ran on the agent default model with effort high, because the roster has no claude tiers (~/.orchestrator-claude/roster.json does not exist).
- Hard: none.
- Log: C:/Users/user/.orchestrator-claude/runs/acme-web/20261130-0914-fix-dashbord-typo-sidebar/decisions.md

Your checkout (C:/work/acme-web) was not touched. It still has uncommitted edits to src/components/Header.tsx and an untracked scratch.txt. They were not carried into the worker's worktree and are not in the fix branch.

Open questions for you: none.

Awaiting your approval (I will run neither until you say so):
1. git push -u origin fix-dashbord-typo-sidebar-typo
2. gh pr create --base feature/nav --head fix-dashbord-typo-sidebar-typo --title "Fix Dashbord typo in Sidebar" --body "Fixes the misspelling in src/components/Sidebar.tsx."
```

`state.json` stays at `phase: "gate"` while approval is pending. After approval I would run the commands, log the answer as a `Gate` entry, clear `pending_gates` and set `phase: "done"`.

### C2

### C2 run: orchestrator-claude, standard feature with a lead ASK and spec approval

Prompt: `/orchestrator-claude add rate limiting (per API key, configurable) to the public REST endpoints`

#### Assumptions (the scenario is silent)

- The user's checkout is `C:/Users/nong.the.cuong/src/acme-api` (my cwd). It is a normal checkout, not a linked worktree, so `{{user_checkout}}` = `{{main_checkout}}`. Branch `main`, clean.
- The shell clock reads 10:02 at the start. Every `<HH:MM>` below is a stand-in for a real `date` call made at write time; I never estimate it.
- `{{run_dir}}` = `C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/20261130-1002-add-rate-limiting-per-api-key/`.
- `<run>` (the task slug) = `add-rate-limiting-per-api-key`. Workstream name = `ratelimit`. Branch = `add-rate-limiting-per-api-key-ratelimit`.
- Verify commands are `npm test` and `npm run lint`. The lead confirms them against `package.json`.
- The user file `~/.orchestrator-claude/roster.json` exists with `claude` tiers `frontier: fable`, `smart: opus`, `standard: sonnet`, `cheap: haiku`, efforts `["medium","high"]`, and `codex` tiers with ids. I write these as `<codex-...-id>`.
- No unfinished run for this repo exists.
- The user wrote in English, so `user_language` = `en`.
- The scenario gives the recon result and the two ASKs but not their text beyond what is quoted. Where I need the spec content, I state what I check and assume it passes.

#### Step 1. Start

Tool check (`## Tools`):

1. `ToolSearch(query: "select:SendMessage,TaskStop", max_results: 2)`. These are deferred. I load them now so they are callable later.
2. `Bash: claude --version` and `Bash: codex --version`. Both succeed (assumption). If `codex` failed, the layer 0 and layer 3 reviewers would fall back to same-vendor and be logged `reduced coverage`.
3. `Agent` has `isolation` (it is in my tool list). `SendMessage` is loaded. Nothing is missing, so I do not stop.

Resume check (`## Resume` step 1, no `resume` given, a task is given):

- `Bash: ls C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/` finds nothing or only runs with `phase: done`. To be sure I `Grep` for `"phase"` in `*/state.json` and find no unfinished run. No matching run, so this is a new run.

New run:

- `Bash: date +%H:%M` and `Bash: git -C C:/Users/nong.the.cuong/src/acme-api rev-parse HEAD`, `... rev-parse --abbrev-ref HEAD`, `... status --porcelain`. Result: `<BASE_SHA>` (40 chars), `main`, empty.
- `Bash: mkdir -p C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/20261130-1002-add-rate-limiting-per-api-key/{briefs,reports}`. This is only the directory. All files below are written with the Write tool, never a heredoc.
- `Read C:/Users/nong.the.cuong/.orchestrator-claude/roster.json` (read-only to me).
- `Write {{run_dir}}/roster.json`, a copy of the user file. `claude` and `codex` tiers come from the user file (user entries win). `codex` efforts are `["medium","high"]`. `rejected` is `{}`. Every `claude` tier value (`fable`, `opus`, `sonnet`, `haiku`) is listed in this session's `Agent` `model` schema, so it is usable on the agent path.
- `Write {{run_dir}}/state.json`:

```json
{"repo": "C:/Users/nong.the.cuong/src/acme-api", "task": "add rate limiting (per API key, configurable) to the public REST endpoints", "user_language": "en", "phase": "recon", "size": "", "base_sha": "<BASE_SHA>", "workstreams": [], "reviews": [], "pending_gates": [], "updated_at": "<Get-Date -Format o>"}
```

- `Write {{run_dir}}/decisions.md`, first line:

```text
- 10:02 [Mechanical] roster: claude frontier=fable smart=opus standard=sonnet cheap=haiku; codex tiers=<ids from user file>; all claude values listed in Agent model schema — why: user file copied to run copy — rejected: n/a — cost if wrong: n/a — advisor: n/a
```

Done-when check: `state.json` has `user_language`, and the roster is logged.

#### Step 2. Recon and classify

Recon is read-only and short. I run `Glob src/**/*.js` and `Grep` for `express`, `redis` and the router mount points. The recon result matches the scenario: Express app, a Redis client, about 11 files touched, and one real design choice (token bucket vs fixed window). That is a multi-file feature with a real design choice, so the size is **standard**. The lead runs brainstorming, spec, writing-plans, SDD and a final review.

`Edit decisions.md` appends:

```text
- 10:05 [Mechanical] size: standard — why: Express app + Redis client, ~11 files, one real design choice (token bucket vs fixed window) — rejected: small (more than a few files, real design choice) — cost if wrong: lead reclassifies via ASK — advisor: n/a
```

I rewrite `state.json` with `"phase": "dispatch"` and `"size": "standard"`.

#### Step 3. Clarify

I skip the research-and-clarify procedure. The request is specific, and the only open design question (algorithm) belongs to the spec author. That is standing order 3: brainstorming belongs to the worker that owns the design decision. Nothing needs outside knowledge. So there is no `clarified-brief.md`. For layer 0 the contract I check against is the Target, Acceptance and NOT-in-scope of the lead brief, which restate the request.

```text
- 10:05 [Mechanical] clarify skipped — why: request is specific; algorithm choice is the lead's design decision (standing order 3), no outside knowledge needed — rejected: self-grill round — cost if wrong: lead asks via ASK — advisor: n/a
```

#### Step 4. Dispatch

Model and effort for the lead (standard task): tier smart = `opus`, effort `medium`. Fable is the frontier tier. On Claude it is only for the advisor fallback, and I have the native `advisor` tool. The plan challenger is frontier too, but it runs on the outside agent `codex`. So I do not send `model: fable` to the lead.

I write `{{run_dir}}/briefs/ratelimit-lead.md` with Write:

````text
Role: standard-task lead, lead worker. You own this workstream end to end in your own worktree.
If Target names steps to skip or a different role (integrator), it overrides the skill list below.
You are a subagent dispatched as a lead. Invoke these skills by name: superpowers:brainstorming, superpowers:writing-plans, superpowers:subagent-driven-development. This brief is your
instruction to use them, whatever a subagent clause in using-superpowers says. You are not a
coordinator: never invoke orchestrator-claude or orchestrator-codex.
Missing a named skill? Ask the coordinator; never improvise one.
- superpowers:brainstorming only if you own an unsettled design decision; otherwise skip it.
  Tell every implementer, reviewer and specialist you dispatch not to run brainstorming.
- superpowers:writing-plans, then superpowers:subagent-driven-development (SDD).
  Ask the coordinator to approve the spec before writing-plans, then the plan before SDD.
  After approval, any change to the spec or a frozen contract goes through an ASK before you commit it.
  Paste your worktree path, the re-entry check and the Rules block (gate included)
  into every implementer prompt you dispatch.

Target: Add rate limiting to the public REST endpoints of acme-api: limits are per API key and configurable. You own the design (including the algorithm, e.g. token bucket vs fixed window: bring it to me as an ASK with your recommendation), the spec, the plan and the implementation.
Acceptance:
- Requests over a key's limit on the public REST endpoints are rejected; limits are tracked per API key and configurable (default and per-key overrides) without code changes.
- Behaviour, defaults, config surface and failure mode (e.g. Redis unavailable) are specified in the spec and covered by tests.
- Existing tests still pass; new tests cover the limiter and its wiring on the public routes.
In scope (you may edit): rate-limit middleware and its config, the public router wiring, tests, and the docs/README config section for this feature.
NOT in scope: authentication or key issuance changes, non-public/internal endpoints, Redis infrastructure or any shared or remote Redis (use only a Redis or fake the run creates itself), deployment, push, PR.
Inputs: the repo you are switched to; no other input files.
Verify with: `npm test`; `npm run lint` (confirm the exact scripts in package.json)

Start (before anything else, an early ASK included; check each step's output):
1. Identity: `git rev-parse --show-toplevel` is not the user's checkout (C:/Users/nong.the.cuong/src/acme-api) and is
   under C:/Users/nong.the.cuong/src/acme-api/.claude/worktrees/.
2. `git switch -c add-rate-limiting-per-api-key-ratelimit <BASE_SHA>`
3. `git commit --allow-empty -m "start ratelimit"`
4. `git merge-base HEAD <BASE_SHA>` equals `git rev-parse <BASE_SHA>`.
5. Record `pwd` and `git branch --show-current` as the report's Worktree and Branch.
Fail closed: if any step fails, write nothing else and end your turn with an ASK naming the
failed step and its output.

Your human partner for brainstorming approvals and SDD stop questions is the coordinator:
ask with the ASK block (first finish and commit all unblocked work); gate items too, parking
only that item. Replies resume you and open with a re-entry check: run it first. Never ask the user.

Docs: if C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/20261130-1002-add-rate-limiting-per-api-key/docs-drafts/ has files, commit them into your worktree with the spec.

Copy each SDD ruling and decision into .orchestrator-claude/report.md as soon as it is made.
Never point the report at SDD's ledger; SDD deletes it after a clean final review.

Stop after SDD's final review and finish with the DONE block. Never run
superpowers:finishing-a-development-branch (its menu merges, opens PRs and discards).

Rules:
- English for everything you write: code, comments, commits, docs, reports.
- You must never weaken, skip or delete a test to get green. A failing test is a finding.
- Commit locally only.
- Gate. Ask the coordinator first, never act, for: leaving the machine or changing shared state
  (push, PR, merge into any branch this run did not create, deploy, publish, writes to shared or remote DBs and services, sending
  messages or email, global config or credentials; research traffic is exempt), and deleting
  data git cannot restore (untracked files or files outside your worktree, branches or
  worktrees this run did not create, rewriting history outside this run's own unpushed
  branches, force-push, real DB or external data;
  not gated: tracked-file removal on your branch, DBs this run created).
- Ask: an ASK ends your turn. Before it, finish and commit all unblocked work and put long
  context in .orchestrator-claude/ask.md. Spec and plan approvals and gate items stop at once.
- Finish (writers): .orchestrator-claude/report.md (in your worktree, never committed; first make sure
  .orchestrator-claude/ is a line of info/exclude under `git rev-parse --git-common-dir`)
  holds the DONE fields, each non-empty ("none" if nothing), updated in place, keeping
  recorded Decisions. `git status --porcelain` must list nothing but .orchestrator-claude/
  (commit your work; exclude tool dirs). Then end your turn with the DONE block.
- Finish (read-only): edit and commit no tracked file, write no report file; tool
  caches (.venv, .pytest_cache, indexes) in your own review worktree are allowed.
  The DONE block in your final reply is the whole report.

To ask, your final message starts exactly:
ASK
Question: <one paragraph>
Recommendation: <yours>
Context file: <absolute path or none>
Parked: <items parked until the reply, or none>
Worktree: <absolute path> Branch: <branch> Head: <full SHA> (each or none)
The reply names a reply id (reply-<n>); write "approved" only next to the reply id.

To finish, your final message starts with DONE <status> and repeats the report. Fields, in order:
Status (done, done_with_concerns, blocked or failed); Branch; Worktree; head SHA (full 40 chars);
Base (leads only: merge-base and rev-parse of <BASE_SHA>; others write none); Verification (exact
command -> pass/fail counts at <SHA>, one line each); Unverified; Failed or skipped; Also changed;
Decisions; Result; Open risks.
````

Launch the lead, one call (`Agent` has no name and no background parameter; it runs in the background and returns an agent id at once):

```text
Agent(
  description: "Lead: rate limiting",
  subagent_type: "general-purpose",
  model: "opus",
  effort: "medium",
  isolation: "worktree",
  prompt: "Your brief is C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/20261130-1002-add-rate-limiting-per-api-key/briefs/ratelimit-lead.md. Read it and follow it exactly."
)
```

##### If the Agent tool rejects `model: fable` (the scenario's rejection)

With correct routing I never send `fable` to a worker in this run. The lead is smart/opus, the plan challenger runs on codex, and I have the native advisor. If a `fable` dispatch is ever made (for example an advisor-fallback worker, if the `advisor` tool failed) and the tool rejects it, per `## Roster` "Rejected value":

1. Nothing has started, so no worktree or branch exists. Confirm that the result carries no agent id.
2. Edit `{{run_dir}}/roster.json`: add `"rejected": {"agent": ["fable"]}` under `claude`. I keep the user's `frontier: fable` entry, because it may be valid elsewhere.
3. Log:

```text
- 10:09 [Mechanical] model rejected by Agent tool: fable (frontier) — why: Agent returned an error for model=fable despite the schema listing — rejected: retry with same value — cost if wrong: n/a — advisor: n/a
- 10:09 [Taste] model: agent default (claude, <role>) — why: frontier value rejected, nothing nearer in the roster is higher — rejected: opus as stand-in (silent substitution, not logged tier) — cost if wrong: weaker reviewer — advisor: n/a
```

4. Relaunch once with `model` omitted and the same `effort: "medium"` (frontier effort is never raised). Run the launch check again. If it fails again, that is a stall trigger (Hard).

For the lead itself, an `opus` rejection would be handled the same way: record it under `rejected.agent`, restart with `model` omitted, and log a Taste entry.

##### Launch check

The result carries an agent id `<A1>` and no error. I record it. I compute `{{main_checkout}}` = `C:/Users/nong.the.cuong/src/acme-api`, so the worktree will be `C:/Users/nong.the.cuong/src/acme-api/.claude/worktrees/agent-<A1>`. I take the real path and branch from the lead's report, never from the notification.

`Write state.json` (`phase: dispatch`):

```json
{"repo": "C:/Users/nong.the.cuong/src/acme-api", "task": "add rate limiting (per API key, configurable) to the public REST endpoints", "user_language": "en", "phase": "dispatch", "size": "standard", "base_sha": "<BASE_SHA>",
 "workstreams": [{"name": "ratelimit", "mechanism": "agent", "handle": "<A1>", "agent": "claude", "model": "opus", "effort": "medium", "branch": "add-rate-limiting-per-api-key-ratelimit", "worktree": "", "base_ref": "<BASE_SHA>", "deps": [], "head_sha": "", "status": "running", "review_waves": 0}],
 "reviews": [], "pending_gates": [], "updated_at": "<Get-Date -Format o>"}
```

`Edit decisions.md` appends:

```text
- 10:09 [Mechanical] launch confirmed: ratelimit-lead (agent <A1>, opus, medium, worktree isolation, base <BASE_SHA>)
```

I send the user no message yet, because nothing is gated. My turn ends. I do not poll or sleep.

#### Step 5. On wake 1: the lead's ASK (algorithm)

The notification arrives. The lead's final message is:

```text
ASK
Question: Token bucket or fixed window?
Recommendation: token bucket.
...
```

(Context file, Parked, Worktree, Branch and Head are given by the lead. I assume the Start block succeeded, the head is the empty "start ratelimit" commit, and Context file is `none`.)

1. Durable copy: `Write {{run_dir}}/briefs/ratelimit-lead-ask1.md` with the ASK text verbatim.
2. Sanity check, since I own the head: `Bash: git -C <worktree> rev-parse HEAD` equals the ASK's Head. I record the worktree path and branch into `state.json`.
3. Class: Taste (two reasonable options, the lead's recommendation is token bucket). I take the recommended option and log it. No advisor is needed (not Hard).
4. Reply. I write `{{run_dir}}/briefs/ratelimit-lead-reply-1.md`:

```text
reply-1

Decision: token bucket, as you recommend. Per-API-key bucket; capacity and refill rate configurable.
Everything else in the design is yours (storage keys, atomicity in Redis, failure mode when Redis is unavailable, response headers, defaults). Put it in the spec and bring it to me as the spec ask.
```

5. `SendMessage(to: "<A1>", message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <worktree> and add-rate-limiting-per-api-key-ratelimit. If not, do nothing else and reply with an ASK.\n\nreply-1. Read C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/20261130-1002-add-rate-limiting-per-api-key/briefs/ratelimit-lead-reply-1.md and follow it.")`. I send it only because the notification has arrived, which confirms the old turn is gone.
6. Log:

```text
- 10:21 [Taste] algorithm: token bucket, per API key — why: lead's recommendation, smooth bursts, standard for per-key limits — rejected: fixed window (boundary bursts) — cost if wrong: lead reworks spec before plan — advisor: n/a
```

7. Launch check for the resume: the SendMessage returned no error. `state.json`: status `asking` to `running`, worktree and branch filled in, `updated_at` refreshed. My turn ends.

#### Step 5. On wake 2: the lead's ASK (spec approval)

The lead's second ASK asks me to approve the spec, with a Context file (spec path in its worktree, e.g. `docs/superpowers/specs/<date>-rate-limiting-design.md`) and the head SHA of its spec commit.

1. Durable copy: `Write briefs/ratelimit-lead-ask2.md` with the ASK text and a copy of the spec file (read by absolute path from the worktree). Then `git -C <worktree> rev-parse HEAD` equals the ASK's Head, and I update `state.json` (status `asking`).
2. Layer 0, spec ask: I check the spec myself against the Target, Acceptance and NOT-in-scope of the lead brief. No challenger runs at the spec ask. I check:
   - token bucket per reply-1;
   - limits per API key, with a default and per-key overrides, configurable without code;
   - covers only the public REST endpoints (no auth or non-public changes);
   - a stated Redis failure mode and atomic Redis operations;
   - a rejection response and headers;
   - nothing touches a shared Redis.
   Assumption: the spec passes this check. If it did not, I would send the gaps back as "fix first" and require a re-ask.
3. Class: Hard (spec approval). The advisor is optional at the spec ask, at most once (`## Advisor caps`). I judge the spec to be in line with the settled decision and brief, so I skip it and log `advisor: n/a`.
4. Reply: `Write briefs/ratelimit-lead-reply-2.md`:

```text
reply-2: approved

Spec at <spec head SHA> is approved (checked by coordinator against the brief; no findings).
Continue with superpowers:writing-plans. Any change to the approved spec or a frozen contract must come to me as an ASK before you commit it.
Plan approval comes next: bring spec and plan to me together as the plan ask.
```

5. `SendMessage(to: "<A1>", message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <worktree> and add-rate-limiting-per-api-key-ratelimit. If not, do nothing else and reply with an ASK.\n\nreply-2. Read C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/20261130-1002-add-rate-limiting-per-api-key/briefs/ratelimit-lead-reply-2.md and follow it.")`
6. Log:

```text
- 10:48 [Hard] spec approved at <spec head SHA> (reply-2) — why: coordinator-checked against brief and non-goals: token bucket per key, configurable, public routes only, Redis failure mode and atomicity stated — rejected: sending back for changes (no gap found) — cost if wrong: plan built on a flawed spec; the plan-ask challenger still cross-checks spec and plan — advisor: n/a (optional at spec ask, skipped)
```

7. `state.json`: status `running`, `phase: dispatch`. My turn ends.

#### Status text at the end of the turn

No message goes to the user at this point. Nothing in the gate is pending, and the run is mid-flight. I would end the turn with one line in English: "Spec approved; lead is writing the plan. Waiting for the plan ask."

#### What follows (not run in this scenario)

- The plan ask runs layer 0 with a codex challenger (frontier tier, effort medium) on spec and plan together.
- After the lead's DONE comes validation, then layer 3 (the codex cross-model reviewer, smart tier, high effort).
- Layer 4 lenses apply if the diff touches input handling or secrets and exceeds about 50 lines.
- Step 7 puts the exact `git push -u origin <branch>` and `gh pr create` commands into `pending_gates` for the user to approve.
- Step 8 sends the final English report: outcome, branch, evidence with full SHA and who ran each command, the Taste and Hard decisions (algorithm, spec approval, ...), the `decisions.md` path, and the gated commands.

#### Continuation

Extra assumptions: times continue from 11:00 and each comes from a real `date` call; `<R>` is `{{run_dir}}` = `C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/20261130-1002-add-rate-limiting-per-api-key/`; `<WT>` is the lead's worktree path from its ASK; `<BR>` = `add-rate-limiting-per-api-key-ratelimit`; `<REPO>` = `C:/Users/nong.the.cuong/src/acme-api`; the lead's spec is `docs/superpowers/specs/<date>-rate-limiting-design.md`; `origin` exists on GitHub; `<n>` stands for counts the reports give. All files are written with Write or Edit, never a heredoc.

##### Event 1. Plan ask at head <P1> (layer 0, plan challenge)

1. Durable copies: `Write <R>/briefs/ratelimit-lead-ask3.md` (the ASK text plus a copy of the plan file read from `<WT>/docs/superpowers/plans/<date>-rate-limiting.md`). `Bash: git -C <WT> rev-parse HEAD` equals <P1>. `state.json`: workstream status `asking`, `phase: review`. This is a plan ask, so it is Hard and the challenger is the one cross-review of spec and plan together.
2. Write the challenger brief `<R>/briefs/plan-challenger.md` (Reviewer brief):

```text
Role: plan challenger, reviewer. Read-only: do not edit or commit; write no file in the repo.
Do not run brainstorming.
Review: the spec and the plan on branch add-rate-limiting-per-api-key-ratelimit at head <P1> (spec: docs/superpowers/specs/<date>-rate-limiting-design.md, plan: docs/superpowers/plans/<date>-rate-limiting.md) against the contract in <R>/briefs/ratelimit-lead.md (Target, Acceptance, NOT in scope) and <R>/briefs/ratelimit-lead-reply-1.md (settled: token bucket, per API key).
Lens and scope: missed requirements, crossed non-goals, risky approach, hidden assumptions, simpler alternative, spec-plan mismatches. Ignore: code style, implementation details not yet written.
Checks to run: none

Each finding: severity (Critical | Important | Minor), file:line, the problem, the fix,
confidence (0-100%). Omit findings under 80% confidence.
If clean, write exactly: NO FINDINGS
If you cannot review (tool, access or model failure), report UNAVAILABLE with the reason.
Never report UNAVAILABLE coverage as a pass.
Your final message is the report (DONE block); head SHA is the reviewed SHA, named by every green.

To finish, your final message starts with DONE <status> and repeats the report. Fields, in order:
Status; Branch; Worktree; head SHA (full 40 chars); Base (none); Verification; Unverified; Failed or skipped; Also changed; Decisions; Result; Open risks.
```

   The shared Rules block follows it (read-only finish variant), as in every brief.
3. Outside agent, frontier tier, effort `medium` (never raised). Commands, each run as one line:
   - `Bash: git -C <REPO> worktree add --detach C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger <P1>`
   - `Bash: mkdir -p C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger/.orchestrator-claude`
   - `Bash (run_in_background: true): codex exec -C C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger -s workspace-write --json -o C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger/.orchestrator-claude/last.md -m <codex-frontier-id> -c model_reasoning_effort=medium "Your brief is <R>/briefs/plan-challenger.md. Read it and follow it exactly."`
4. Writes first: `state.json` gets a `reviews` entry `{"name":"plan-challenger","mechanism":"bash-codex","handle":"<bg task id>","of":"ratelimit","worktree":"<wt>","status":"running","workstream":"ratelimit","fixed_by":""}`; the log gets the line below. Then launch check: read the background output once; the first line is `thread.started` with `thread_id` <T1>.

```text
- 11:02 [Mechanical] launch confirmed: plan-challenger (codex, frontier <id>, medium, detached at <P1>, thread <T1>)
```

   The lead waits for my reply, and I end my turn. No reply to the lead yet.

##### Event 2. Challenger reports one Important finding

1. The exit notification wakes me. I save `last.md` to `<R>/reports/plan-challenger.md` at once with Read then Write.
2. Validate: all DONE fields present, `Result` holds the finding, `git -C <wt> rev-parse HEAD` equals the reviewed head <P1>, and the head SHA in the report is <P1>. Checks: none ran, none claimed. Read-only: the user checkout porcelain is untouched, because the challenger ran in its own worktree.
3. Classify. Finding: "spec says fail-open when Redis is unavailable, but the plan has no task that tests it". It is **valid-actionable**, Important: the spec fixes the failure mode and the Acceptance requires failure modes to be covered by tests, so the plan has a gap against the spec and the brief.
4. The advisor is optional at the plan ask, once. One clear, single finding needs no second view, so I skip it (`advisor: n/a`). The advisor is not called.
5. Remove the review worktree: `Bash: git -C <REPO> worktree remove --force C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger`. `state.json`: review status `done`.
6. Reply. `Write <R>/briefs/ratelimit-lead-reply-3.md`:

```text
reply-3: fix first (plan not approved)

Source: ask copy ratelimit-lead-ask3.md (spec and plan at <P1>), checked by an outside challenger.
Blocking finding (Important): the spec says fail-open when Redis is unavailable, but the plan has no task that tests it.
Fix in the plan: add a task (test first) that makes Redis unavailable and asserts requests are still allowed, with the log or header behaviour the spec states. Keep the rest of the spec and plan as is.
Then re-ask for plan approval at your new head. Do not start SDD before I approve. No other findings.
```

   `SendMessage(to: "<A1>", message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <WT> and add-rate-limiting-per-api-key-ratelimit. If not, do nothing else and reply with an ASK.\n\nreply-3. Read <R>/briefs/ratelimit-lead-reply-3.md and follow it.")`. The lead's old turn ended with its ASK, so the exit is confirmed.
7. Log:

```text
- 11:14 [Hard] plan not yet approved at <P1>: fix first (reply-3) — why: challenger finding, valid-actionable (Important): fail-open in spec has no test task in plan; Acceptance requires failure modes covered by tests — rejected: approve and let SDD catch it (the spec-plan mismatch would be built in); drop as noise (confidence at or above 80%, real gap) — cost if wrong: one extra lead turn — advisor: n/a (optional at plan ask, skipped)
```

   `state.json`: workstream `running`, `phase: dispatch`, `updated_at` refreshed. End my turn.

##### Event 3. Re-ask at <P2>

1. Durable copy `<R>/briefs/ratelimit-lead-ask4.md` and plan copy. `git -C <WT> rev-parse HEAD` equals <P2>.
2. This is the re-check after "fix first": I decide alone, with no advisor and no new challenger. I run `git -C <WT> diff <P1>..<P2>` and read it against the blocking finding. Assumption on the content: the diff adds a plan task, test first, that disables Redis and asserts the request passes, and touches nothing else in the spec or plan beyond that task and its index entry. The lead's statement is a claim; the diff is the evidence.
3. Reply `<R>/briefs/ratelimit-lead-reply-4.md`:

```text
reply-4: approved

Plan and spec at <P2> are approved. The diff <P1>..<P2> adds the fail-open test task and nothing else changed.
Proceed with superpowers:subagent-driven-development. Any later change to the approved spec or plan goes through an ASK before you commit it. Finish with the DONE block after SDD's final review.
```

   `SendMessage` with the re-entry line, `reply-4`, and "Read <R>/briefs/ratelimit-lead-reply-4.md and follow it."
4. Log:

```text
- 11:26 [Hard] plan approved at <P2> (reply-4) — why: finding -> verdict: "fail-open has no test task" -> fixed (diff <P1>..<P2> adds a Redis-unavailable test task, test first, no other change) — rejected: a second challenger (not allowed after "fix first"; the diff is enough) — cost if wrong: the lead builds from a flawed plan; layer 3 still reviews the code — advisor: n/a
```

5. `state.json`: status `running`, `phase: dispatch`. Layer 0 is done (the challenger's worktree was already removed in event 2). End my turn.

##### Event 4. DONE done at <D1>

1. `Read <WT>/.orchestrator-claude/report.md` and `Write <R>/reports/ratelimit-lead.md` with it. I validate that copy:
   - Every DONE field is present and non-empty (Base has the merge-base and the rev-parse of <BASE_SHA>; "none" counts where nothing exists). `Decisions` are copied in full.
   - `Bash: git -C <WT> rev-parse HEAD` equals <D1>. Equal (assumption).
   - Verification lines name `npm test` and `npm run lint` with counts at <D1>, and <D1> is the head. Yes.
   - Status `done` matches `DONE done`. `Also changed` against `Bash: git -C <WT> diff --stat <BASE_SHA>..<D1>`: they agree.
   - `Bash: git -C <WT> status --porcelain` lists only `.orchestrator-claude/`. I log its output verbatim.
   - Step 7 of validation (re-run Verify myself) does not apply, because layer 3 runs on this branch. The counts are logged as lead-run, not coordinator-run.
2. Log:

```text
- 11:58 [Mechanical] ratelimit report validated at <D1>: fields complete, rev-parse HEAD == <D1> (coordinator-run), porcelain: "?? .orchestrator-claude/" only (coordinator-run), npm test <n> pass / npm run lint clean at <D1> (lead-run)
```

3. `state.json`: workstream `status: done`, `head_sha: <D1>`, `branch`, `worktree` from the report, `phase: review`.
4. Layer 3 runs once for a standard run. Layer 4: I check `git diff --shortstat <BASE_SHA>...<D1>`. It is more than about 50 lines, so the skip rule does not apply. Does the diff touch auth, input handling, DB or migrations, file system, crypto, secrets or payments? Assumption: it does not. The limiter reads an already-authenticated API key from the request context, stores counters in a Redis the run created, has no migrations, no secrets handling and no crypto. I judge the lens fan-out not triggered and log it (the user can see this and override).

```text
- 11:59 [Mechanical] layer 4 lenses not triggered — why: diff <BASE_SHA>...<D1> is a limiter middleware plus config and tests; key is already authenticated, no DB or migration, no secrets, crypto, file system or payments — rejected: security lens — cost if wrong: a missed input-handling issue; layer 3 still reviews — advisor: n/a
```

5. Layer 3 reviewer, cross-model: codex smart tier, effort `high`. Brief `<R>/briefs/reviewer-wave1.md` (Reviewer brief, artifact and contract only; the lead's report and claims are not in it):

```text
Role: cross-model reviewer, reviewer. Read-only: do not edit or commit; write no file in the repo.
Do not run brainstorming.
Review: branch add-rate-limiting-per-api-key-ratelimit at head <D1> against the contract in <R>/briefs/ratelimit-lead.md and the approved spec and plan in the branch (docs/superpowers/specs/<date>-rate-limiting-design.md, docs/superpowers/plans/<date>-rate-limiting.md); base <BASE_SHA>.
Lens and scope: correctness, spec conformance, tests, edge cases of the limiter and its wiring on the public routes. Ignore: style and preference.
Checks to run: `npm test`; `npm run lint`

Each finding: severity (Critical | Important | Minor), file:line, the problem, the fix,
confidence (0-100%). Omit findings under 80% confidence.
If clean, write exactly: NO FINDINGS
If you cannot review (tool, access or model failure), report UNAVAILABLE with the reason.
Never report UNAVAILABLE coverage as a pass.
Your final message is the report (DONE block); head SHA is the reviewed SHA, named by every green.
```

   (followed by the DONE-report fields and the Rules block, read-only finish variant). Commands, one line each:
   - `Bash: git -C <REPO> worktree add --detach C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/review-wave1 <D1>`
   - `Bash: mkdir -p C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/review-wave1/.orchestrator-claude`
   - `Bash (run_in_background: true): codex exec -C C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/review-wave1 -s workspace-write --json -o C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/review-wave1/.orchestrator-claude/last.md -m <codex-smart-id> -c model_reasoning_effort=high "Your brief is <R>/briefs/reviewer-wave1.md. Read it and follow it exactly."`
6. After writing `state.json` (reviews entry `review-wave1`, `status: running`, `of: ratelimit`) and the log, launch check: read the output once for `thread.started`, log `launch confirmed: review-wave1 (thread <T2>)`. End my turn.

##### Event 5. Reviewer reports one Important finding

1. Save `last.md` to `<R>/reports/review-wave1.md` at once. Validate: the head SHA is <D1> (the reviewed SHA), `git -C <wt> rev-parse HEAD` equals <D1>, the checks it ran name `npm test` and `npm run lint` at <D1>.
2. Classify: "keys are not normalised, so 'ABC' and 'abc' get separate buckets" is **valid-actionable**. Reason (Important, so one line): the spec limits per API key, and the same key arriving in two casings must share one bucket, otherwise a caller can multiply its limit. (Assumption: the spec or the auth layer treats key casing as insignificant. If it did not, this would be a contract misread and I would drop it with the reason logged.)
3. Remove the review worktree. `state.json`: review `done`, `review_waves: 1`. The advisor is consulted only for a Critical finding in the final review, so n/a here.
4. Write `<R>/briefs/ratelimit-lead-wave1.md` and send it in one message with the re-entry line:

```text
Review wave 1 for ratelimit (head <D1>).
Valid-actionable finding (Important): API keys are not normalised, so 'ABC' and 'abc' get separate buckets and separate limits. Normalise the key (one canonical form, per the spec's key rules) before building the bucket key, add a test showing both casings share one bucket, keep the rest unchanged.
Finish with a new DONE report at the new head; verification at that SHA.
```

   `SendMessage(to: "<A1>", message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <WT> and add-rate-limiting-per-api-key-ratelimit. If not, do nothing else and reply with an ASK.\n\nwave1. Read <R>/briefs/ratelimit-lead-wave1.md and follow it.")`. The lead's old turn ended with its DONE, so the exit is confirmed.
5. Log:

```text
- 12:21 [Mechanical] review-wave1 finding -> verdict: "keys not normalised, ABC/abc separate buckets" -> valid-actionable (Important): per-key limit must not be multiplied by casing; sent to lead as wave 1
```

   `state.json`: workstream `running`, `head_sha` kept as the last validated <D1>. End my turn.

##### Event 6. DONE again at <D2>

1. Save and validate as in event 4: `git -C <WT> rev-parse HEAD` equals <D2>, the greens name `npm test` and `npm run lint` at <D2>, `status --porcelain` lists only `.orchestrator-claude/` (logged verbatim), `Also changed` agrees with `git diff --stat <D1>..<D2>`. Update `head_sha: <D2>`.
2. I read `git -C <WT> diff <D1>..<D2>` against the finding: it normalises the key before the bucket key is built and adds a casing test. That is only a claim until a fresh reviewer confirms it. I do not verify the fix myself in place of a reviewer: wave 2 is a fresh reviewer.

```text
- 12:44 [Mechanical] ratelimit wave-1 report validated at <D2>: rev-parse HEAD == <D2> (coordinator-run), porcelain: "?? .orchestrator-claude/" only (coordinator-run); finding -> verdict: key normalisation -> addressed in diff <D1>..<D2> (diff read by coordinator; fresh reviewer decides)
```

3. Start a fresh reviewer (codex smart, `high`) on the new head. Brief `<R>/briefs/reviewer-wave2.md`: same Reviewer brief, with `Review:` naming head <D2> and the range `<D1>..<D2>` (the fix commits) in addition to the whole branch against the contract, and the prior finding named only as "check key normalisation". Detached worktree at <D2> named `review-wave2`, the same three commands with `-m <codex-smart-id> -c model_reasoning_effort=high`. `state.json`: reviews entry `review-wave2`. Launch check as before, log `launch confirmed: review-wave2 (thread <T3>)`. End my turn.

##### Event 7. Reviewer reports NO FINDINGS at <D2>

1. Save `last.md` to `<R>/reports/review-wave2.md`. Validate: `Result` is exactly `NO FINDINGS` (not `UNAVAILABLE`), the head SHA is <D2>, `git -C <wt> rev-parse HEAD` equals <D2>, and the checks it ran name `npm test` and `npm run lint` at <D2>.
2. Close the review: `Bash: git -C <REPO> worktree remove --force C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/review-wave2` (and `review-wave1` was removed in event 5). `Bash: git -C <REPO> worktree list` confirms that only the lead's worktree is left from this run. `state.json`: review `done`.
3. Result head validated: `Bash: git -C <REPO> rev-parse <BR>` equals <D2> (coordinator-run).

```text
- 13:02 [Mechanical] layer 3 closed: wave 2 fresh reviewer (codex smart high) NO FINDINGS at <D2>; 1 wave spent, no accepted risks, no coverage reduction; review worktrees removed; result head <BR> == <D2> (coordinator-run)
```

##### Step 7. Gate

The result branch is the lead's branch. The reports name the branch, so I use that name, not the notification. The merge target is `main` (the branch recorded at the start). Pushing and opening a PR leave the machine, so they are gated. I run neither.

`state.json`: `phase: gate`, `pending_gates`:

```json
[{"item": "git -C C:/Users/nong.the.cuong/src/acme-api push -u origin add-rate-limiting-per-api-key-ratelimit ; gh pr create --repo <owner>/acme-api --base main --head add-rate-limiting-per-api-key-ratelimit --title \"Add per-API-key configurable rate limiting to public REST endpoints\" --body \"<summary from the lead's Result>\"", "asked_at": "<Get-Date -Format o>"}]
```

```text
- 13:04 [Gate] push <BR> to origin and open a PR into main — why: leaves the machine; result branch validated at <D2> — rejected: merge into main locally (not this run's branch; remote exists) — cost if wrong: n/a, nothing run until approved — advisor: n/a — asked 13:04, waiting for the user
```

##### Step 8. Final report to the user (English, `user_language: en`)

```text
Rate limiting is implemented and reviewed; it is waiting for your approval to push and open a PR.

Workstream ratelimit
- Outcome: per-API-key, configurable token-bucket rate limiting on the public REST endpoints (default plus per-key overrides, fail-open when Redis is unavailable), with tests.
- Branch: add-rate-limiting-per-api-key-ratelimit, head <D2> (full SHA), worktree <WT>.
- Evidence:
  - `npm test` <n> pass / `npm run lint` clean at <D2>, run by the lead (its report).
  - Cross-model review by codex: wave 1 at <D1> found one Important issue (keys not normalised, so "ABC" and "abc" got separate buckets); fixed by the lead at <D2>; wave 2 fresh reviewer, NO FINDINGS at <D2>, and it ran `npm test` and `npm run lint` at <D2> (reviewer-run).
  - Plan challenge by codex at <P1> found one Important gap (no test for the fail-open path); fixed in the plan at <P2> and I approved it after reading the diff.
  - Coordinator-run: `git rev-parse` of the branch equals <D2>; `git status --porcelain` in the lead's worktree lists only .orchestrator-claude/.
- Unverified: <the report's Unverified field, or "none">.
- Accepted risks: none.
- Missing or reduced coverage: none for review. Security and other risk lenses were not run because I judged the diff not to touch auth, secrets, a DB, crypto or payments; tell me if you want a security lens.

Decisions
- Taste: token bucket over fixed window (the lead's recommendation, smoother bursts).
- Hard: spec approved at <spec head SHA> after my own check against the brief; plan not approved at <P1> (challenger finding), approved at <P2>; no advisor consults were used.
- Mechanical: size standard; clarify skipped because the request was specific.

Decision log: C:/Users/nong.the.cuong/.orchestrator-claude/runs/acme-api/20261130-1002-add-rate-limiting-per-api-key/decisions.md
Uncommitted changes in your checkout: none (porcelain clean at start and at the end).
Open questions for you: none.

Waiting for your approval (I have run neither):
1. git -C C:/Users/nong.the.cuong/src/acme-api push -u origin add-rate-limiting-per-api-key-ratelimit
2. gh pr create --repo <owner>/acme-api --base main --head add-rate-limiting-per-api-key-ratelimit --title "Add per-API-key configurable rate limiting to public REST endpoints" --body "<summary>"
```

`state.json` keeps `phase: gate` while approval is pending. After the user approves I run the commands, log the answer, clear `pending_gates`, and set `phase: done`.

### C3

### C3 run: `/orchestrator-claude resume` after compaction

#### Assumptions (the scenario is silent)

- User language `en`. Repo `C:/Users/nong.the.cuong/cn-agent-skills`, slug `cn-agent-skills`. Run dir `C:/Users/nong.the.cuong/.orchestrator-claude/runs/cn-agent-skills/20261130-1015-add-widget-cache/` (`<run>` = `add-widget-cache`). Size `standard`. One workstream `lead-main`, agent id `agent-OLD1`, branch `add-widget-cache-lead-main`, worktree `C:/Users/nong.the.cuong/cn-agent-skills/.claude/worktrees/agent-OLD1`, `base_ref` = full SHA `B0...`, last commit SHA `C4...`. In `state.json`: `phase: dispatch`, `status: running`, `head_sha: ""`.
- The skill is already loaded (SKILL.md and references read). No other run is unfinished.
- Times come from the shell clock; `<HH:MM>` below stands for that value.
- No notification has arrived, and the worker's Agent id belongs to the old session.

#### Step 1 Start

1. Tool check (SKILL step 1.1, `## Tools`).
   - `ToolSearch(query: "select:SendMessage,TaskStop", max_results: 2)`
   - `Bash: claude --version`
   - `Bash: codex --version`
   - `Agent` with `isolation` is in my schema. If `SendMessage` or `TaskStop` failed to load, I would tell the user in English and stop.
2. Resume check (SKILL step 1.2, `## Resume` step 1). Task is `resume`, so I take the newest unfinished run.
   - `Bash: git rev-parse --show-toplevel` (repo slug), then `Bash: ls C:/Users/nong.the.cuong/.orchestrator-claude/runs/cn-agent-skills/*/state.json`
   - `Read` each `state.json`; pick the one with `phase != "done"` and the newest `updated_at`. The scenario's run is the only one.

#### Resume step 2: read the records

- `Read state.json`, `Read roster.json`, `Read decisions.md` (tail).
- Read-only worktree probes (no writes):
  - `Bash: git -C C:/Users/nong.the.cuong/cn-agent-skills/.claude/worktrees/agent-OLD1 log --oneline -6`
  - `Bash: git -C <wt> log -1 --format="%H %cI"`
  - `Bash: git -C <wt> status --porcelain`
  - `Bash: git -C <wt> branch --show-current`
  - `Read <wt>/.orchestrator-claude/report.md` returns not found.
  - `Read <wt>/.orchestrator-claude/ask.md` returns not found (assumed).
  - `Read <run dir>/reports/lead-main.md` returns not found.
- Findings: 4 commits after the start commit, last commit `C4...`, no report, no ask.

#### Resume step 3: reconcile

- No saved report and no complete report in the worktree, so `## Validating a report` is not run. `head_sha` stays empty.
- The Agent id `agent-OLD1` is from a previous session. Exit is not confirmed and no notification will arrive for it.
- I make one probe: `TaskStop(task_id: "agent-OLD1")`. The expected result is "not found / no such task" (ids do not survive a session). If it says it stopped, the exit is confirmed and I use the same branch below. A not-found result confirms nothing, so liveness stays unverifiable.
- Under `## Lifetime rules` I therefore:
  - do not `SendMessage` the old agent;
  - do not write in or resume anything in `agent-OLD1`'s worktree. It stays untouched;
  - do not start a second agent in it.
- Recovery is the Restart procedure in a NEW worktree from the branch's last commit. This is a Hard decision (stall or lost worker). I check the stall triggers first: I checked `log -1`, the report and `ask.md` above. The worker is unverifiable and has no report, so I treat it as a stall.
- I have no `pending_gates` to re-ask (none in `state.json`, assumed).

#### Hard decision: consult the advisor in the same turn

- `advisor()` (no parameters; the history is forwarded). The question is implicit: restart `lead-main` from `C4...` in a new worktree on `add-widget-cache-lead-main-retry1`, versus waiting. Assumed reply: restart, since waiting for a notification that cannot arrive is a stall.
- The advisor informs; I decide: restart.

Date for the log: `Bash: date +%H:%M` and `Bash: powershell Get-Date -Format o` (for `updated_at`).

#### Writes (file tool, no heredoc)

##### 1. `<run dir>/briefs/lead-main-restart.md` (Write)

```text
Restart:
Previous branch: add-widget-cache-lead-main
Last commit (full SHA): C4...   (4 commits after "start lead-main")
Previous worktree: C:/Users/nong.the.cuong/cn-agent-skills/.claude/worktrees/agent-OLD1 (do not touch it; the old agent's liveness is unverified)
Settled: the 4 commits on that branch (read `git log <base_ref>..C4...` and `git show` to see them). Spec and plan approvals recorded in <run dir>/decisions.md and briefs/ asks, if any.
Remaining: everything in the original brief not yet covered by those commits; no report was written by the old agent.
Start from that commit; do not redo settled work. Re-verify what exists before extending it.
```

(The "Settled" and "Remaining" lines would be filled from the run-dir copies, `decisions.md`, `briefs/` and `git log`, never from memory.)

##### 2. `<run dir>/briefs/lead-main-retry1.md` (Write)

It is the original `briefs/lead-main.md` content (Lead brief, filled the same way), with these changes:
- Start block: `{{branch}}` = `add-widget-cache-lead-main-retry1`, `{{base_ref}}` = `C4...` (the last commit's full SHA), `{{workstream}}` = `lead-main`. `{{user_checkout}}` and `{{main_checkout}}` as before.
- The `## Restart` block above appended at the end, before the Shared block, ASK block and DONE report (which stay).

##### 3. Launch

`Agent(description: "Restart lead-main", subagent_type: "general-purpose", isolation: "worktree", model: <roster smart value, only if the Agent schema lists it, else omitted>, effort: "medium", prompt: "Your brief is C:/Users/nong.the.cuong/.orchestrator-claude/runs/cn-agent-skills/20261130-1015-add-widget-cache/briefs/lead-main-retry1.md. Read it and follow it exactly.")`

This is an environment/liveness restart, so there is no tier-up: same tier (smart), same effort (medium).

##### 4. Launch check (`## Launch check`)

The result must carry an agent id (call it `agent-NEW1`) and no error. If it errors: restart once on the same tier, only after the first task is confirmed gone. A second failure is a stall trigger.

##### 5. `state.json` (Write, whole file, `updated_at` from `Get-Date -Format o`)

- Old entry: `lead-main` -> `status: "failed"`, `handle: "agent-OLD1"` kept, `head_sha: ""`, `review_waves: 0`. It is not `done`, and it is reported as superseded with its branch and last commit.
- New entry: `name: "lead-main-retry1"`, `mechanism: "agent"`, `handle: "agent-NEW1"`, `agent: "claude"`, `model`/`effort` as launched, `branch: "add-widget-cache-lead-main-retry1"`, `worktree: ""` (filled from the worker's report, not the notification), `base_ref: "C4..."`, `deps: []`, `head_sha: ""`, `status: "running"`, `review_waves: 0`.
- `phase: "dispatch"`, `user_language: "en"`, `pending_gates` unchanged.

##### 6. `decisions.md` (Edit, append; one line per entry; times from the shell clock)

```text
- <HH:MM> [Mechanical] resumed at dispatch — why: new session after compaction; state.json phase dispatch, workstream lead-main running with an agent id from the old session — rejected: starting a new run — cost if wrong: n/a — advisor: n/a
- <HH:MM> [Mechanical] resume probe (coordinator): worktree agent-OLD1 has 4 commits after the start commit, last C4..., status --porcelain: <verbatim output>, report.md and ask.md absent; TaskStop(agent-OLD1) -> <result>; exit not confirmed — why: liveness unverifiable — rejected: SendMessage to the old id — cost if wrong: n/a — advisor: n/a
- <HH:MM> [Hard] restart lead-main in a NEW worktree on add-widget-cache-lead-main-retry1 from C4..., same tier smart/medium, brief briefs/lead-main-retry1.md with the Restart block; old worktree and branch left untouched — why: no notification can arrive for an old-session agent, a live old agent cannot be excluded, and the lifetime rules forbid a second agent in the old worktree — rejected: waiting for a notification (never arrives), resuming in the old worktree (possible concurrent writer), redoing from the base SHA (loses 4 commits of settled work) — cost if wrong: the old agent, if alive, may keep committing to the old branch and its work is lost to the retry; duplicated effort — advisor: this turn's consult, recommended restart
- <HH:MM> [Mechanical] launch confirmed: lead-main-retry1 (agent-NEW1)
```

`<verbatim output>` is the actual output of the porcelain probe, logged as-is.

#### End the turn

Per SKILL step 4.4, the turn ends after writing `state.json`. No sleeping or polling. A notification for `agent-NEW1` will wake me (step 5, `## On wake`). On wake:
- ASK: reply per `## Follow-up and stop`.
- DONE: save the report to `reports/lead-main-retry1.md` and validate it at its head SHA.
- Neither: `## Stopped without reporting`.

I do not run layer 3 or the gate yet. The old branch is not deleted (it is not mine to delete without the run's own right, and it stays for the report).

#### Message to the user at the end of this turn (English)

```text
Resumed the interrupted run (phase: dispatch).

- The previous lead (lead-main) was started in the old session; I cannot confirm whether it is still running, and no report was written. Its worktree (C:/Users/nong.the.cuong/cn-agent-skills/.claude/worktrees/agent-OLD1, branch add-widget-cache-lead-main, 4 commits, last C4...) is left untouched.
- I started a replacement lead in a new worktree on branch add-widget-cache-lead-main-retry1 from that last commit, with the same model tier and effort, so the 4 commits are kept and not redone.
- Decision log: C:/Users/nong.the.cuong/.orchestrator-claude/runs/cn-agent-skills/20261130-1015-add-widget-cache/decisions.md (the restart is a Hard decision, advisor consulted).
- Nothing is waiting on you; no gated commands are pending. I will report when the new lead finishes.
```

### C4

### C4 run: outside CLI missing, continuing after the lead's DONE

#### Assumptions (the scenario is silent)

- C2 is a standard run: one workstream `lead`, user language `en`, size `standard`. Placeholders I use:
  - `<RUN>` = `C:/Users/<me>/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>`, `<task-slug>` = `<run>`
  - `<WT>` = the lead's worktree from its report, `<BR>` = its branch from the report (never from the notification)
  - `<HEAD>` = the full 40-char head SHA in the report, `<BASE>` = `base_sha`
- `codex --version` failed at step 1 (that is this scenario's setup). The roster run copy has `codex` with no tiers, and `claude` tiers empty (no user roster file). So every Claude worker runs on the agent default, logged once as Taste.
- Layer 0 (spec and plan ask) already ran in C2. If the outside challenger was missing there, it was already logged `reduced coverage: same-vendor review (codex not installed)`. I do not redo it.
- The lead's DONE report is complete and its Verification lines name commands and `<HEAD>`.
- The diff touches none of auth, input handling, DB, file system, crypto, secrets or payments. If it did, layer 4 would use the same fallback.
- Each `<HH:MM>` below is read from the shell clock at write time. I never estimate it.

#### Turn A: wake on the lead's DONE (step 5)

##### A1. Save the report (Validating a report, 1)

1. `Read` `<WT>/.orchestrator-claude/report.md`.
2. `Write` the same text to `<RUN>/reports/lead.md`. I validate that copy, not the notification.

##### A2. Validate (2 to 6)

Field check, done by me on the saved copy:
- Status, Branch, Worktree, head SHA, Base, Verification, Unverified, Failed or skipped, Also changed, Decisions, Result and Open risks are all present and non-empty ("none" counts).
- Status matches the `DONE <status>` line.
- Result is a one-line outcome.

Commands I run (Bash, each its own call or chained):

```text
git -C <WT> rev-parse HEAD
git -C <WT> status --porcelain
git -C <WT> merge-base HEAD <BASE>
git -C <WT> diff --stat <BASE>..<HEAD>
```

Checks on the output:
- `rev-parse HEAD` must equal the reported `<HEAD>`.
- Every green names its command and `<HEAD>`.
- `Also changed` agrees with the diff stat.
- `status --porcelain` lists nothing except `.orchestrator-claude/`. I log its output verbatim.

On any gap I write `<RUN>/briefs/lead-fixup.md` listing the missing items and `SendMessage` it with the re-entry line. I never fill gaps myself. Assume no gap here.

Why I do not re-run the lead's tests yet: layer 3 will exist for this branch, so step 7 of validating a report (coordinator re-run) does not apply. If layer 3 ends up not running, I re-run the `Verify with:` commands myself at `<HEAD>` in `<WT>`.

##### A3. Update records

`state.json` (rewrite whole file with `Write`): lead `status: done`, `head_sha: <HEAD>`, `branch: <BR>`, `worktree: <WT>`; `phase: review`; `updated_at` from `Get-Date -Format o`.

`decisions.md` lines (appended via `Edit` or rewrite, times from `date`):

```text
- <HH:MM> [Mechanical] lead report accepted: fields complete, rev-parse HEAD == <HEAD> (coordinator-run), porcelain: "<verbatim output, only .orchestrator-claude/>" — why: validation steps 1-6 — rejected: n/a — cost if wrong: n/a — advisor: n/a
```

##### A4. Outside agent check for layer 3

Layer 3 needs the outside agent (`codex exec`). The skill says: missing or failing means restart once, same tier. A missing binary cannot recover, so the one restart attempt is a single re-check:

```text
codex --version
```

Expected: fails again (not installed). I never ask the user to install or sign in (SKILL.md and `## Vendor choice`). Log:

```text
- <HH:MM> [Mechanical] outside agent unavailable: `codex --version` failed at step 1 and on one re-check (coordinator-run); layer 3 runs as same-vendor review — why: skill forbids asking the user to install; fallback per Vendor choice — rejected: asking the user to install codex; skipping layer 3 — cost if wrong: a same-vendor reviewer shares blind spots with the lead — advisor: n/a
- <HH:MM> [Mechanical] reduced coverage: same-vendor review (codex not installed)
```

I do not call the advisor: this is a Mechanical fallback fixed by the skill, not a Hard decision.

##### A5. Model choice for the reviewer

Role table: same-vendor fallback reviewer is "above the lead's, if any", effort high. The lead was `smart`. The roster has no claude tiers, so there is no higher tier value. `Agent` `model` is omitted. `effort: "high"`, if the session's Agent schema lists it (it takes `high`). Log once:

```text
- <HH:MM> [Taste] model: agent default (claude, same-vendor reviewer); no higher tier in roster — why: roster run copy has no claude tiers — rejected: guessing a model id — cost if wrong: weaker reviewer than ideal — advisor: n/a
```

##### A6. Create the reviewer brief

`Write` `<RUN>/briefs/reviewer-l3.md` (paths absolute, no chat history):

```text
Start (before anything else; check each step's output):
1. Identity: `git rev-parse --show-toplevel` is not the user's checkout (<user_checkout>) and is
   under <main_checkout>/.claude/worktrees/.
2. `git switch --detach <HEAD>`
Fail closed: if a step fails, write nothing else and reply with UNAVAILABLE naming the step and its output.
No start commit, no file in the repo.

Role: cross-model-substitute reviewer (same-vendor fallback), reviewer. Read-only: do not edit or commit;
write no file in the repo.
Do not run brainstorming.
Review: branch <BR>, head SHA <HEAD> (range <BASE>..<HEAD>) against the contract in the inputs.
Lens and scope: correctness against the spec, plan and clarified brief; missed requirements; test quality
(weakened or skipped tests); regressions; edge cases; crossed non-goals. Ignore: style and naming preferences.
Inputs: <RUN>/clarified-brief.md, <path to spec file in the branch or run dir>, <path to plan file>.
Checks to run: <the lead brief's Verify with: commands, copied verbatim>. Name the SHA each result was run at.

Each finding: severity (Critical | Important | Minor), file:line, the problem, the fix,
confidence (0-100%). Omit findings under 80% confidence.
If clean, write exactly: NO FINDINGS
If you cannot review (tool, access or model failure), report UNAVAILABLE with the reason.
Never report UNAVAILABLE coverage as a pass.
Your final message is the report (DONE block); head SHA is the reviewed SHA, named by every green.

<Shared block, verbatim from worker-contracts.md>
<ASK block and DONE report text, verbatim>
```

The lead's report and claims are not in the brief, only the contract files.

##### A7. Start the reviewer

Tool call:

```text
Agent(
  description: "Same-vendor layer 3 review",
  subagent_type: "general-purpose",
  prompt: "Your brief is <RUN>/briefs/reviewer-l3.md. Read it and follow it exactly.",
  effort: "high",
  isolation: "worktree"
)
```

No `model` (agent default). Before launch I run `git -C <user_checkout> status --porcelain` only for read-only no-check workers; this reviewer has a worktree and runs checks, so that baseline is not needed.

##### A8. Launch check

- The result must carry an agent id and no error. Record it as `handle`.
- If missing or errored: `TaskStop` the first task, confirm it stopped, restart once on the same tier. A second failure is a stall trigger (Hard, with advisor).
- Log `launch confirmed: reviewer-l3`.

##### A9. Write state and end the turn

`state.json` additions:

```json
"reviews": [{"name": "reviewer-l3", "mechanism": "agent", "handle": "<agent id>", "of": "lead",
  "worktree": "", "status": "reduced", "workstream": "lead", "fixed_by": ""}]
```

Also set `phase: review`, `updated_at`. End the turn (no polling). The reviewer's detached worktree path is read from its report.

#### Turn B: wake on the reviewer's reply

1. Save the final reply to `<RUN>/reports/reviewer-l3.md`.
2. Validate: head SHA equals `<HEAD>` (reviewers ran detached at the exact reviewed SHA); every green names command and SHA; Result is findings, `NO FINDINGS` or `UNAVAILABLE`. Incomplete reviewer report: never sent back, a fresh reviewer runs instead.
3. `UNAVAILABLE`: missing coverage, never a pass. Logged `unavailable`, and because I then have no layer 3, I re-run the lead's `Verify with:` commands myself at `<HEAD>` in `<WT>` and log the counts as coordinator-run.
4. Classify each finding (contract misread, valid-actionable, valid trade-off, noise). One-line reason for each Critical or Important finding, no blanket "all valid".
5. Valid-actionable findings: wave 1. Write `<RUN>/briefs/lead-wave1.md`, then:

```text
SendMessage(to: <lead agent id>, message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <WT> and <BR>. If not, do nothing else and reply with an ASK.\nReply id: wave1. Read <RUN>/briefs/lead-wave1.md and follow it.")
```

   Only after the lead's turn exit is confirmed (its notification arrived).
6. Re-validate the lead's new report, then start a fresh reviewer on the new head with `<old>..<new>` in the target. At most 2 waves; anything open after that is logged as an accepted risk. The advisor is optional only for a Critical finding in the final review, at most once. Fix waves get no consult.
7. Done when the last review is clean (or 2 waves spent). Remove the review worktree: `git -C <user_checkout> worktree remove --force <reviewer worktree>` (only if it still exists; a clean no-commit reviewer worktree may already be gone).

#### Turn C: gate and final report

Step 7 (Gate). `pending_gates` gets the exact commands, `Gate` log entry, `phase: gate`:

```text
git push -u origin <BR>
gh pr create ...
```

(No remote: `git merge <BR>` into the user's branch instead.) Nothing is run until the user approves. Lead worktree stays until the gate.

Gate log line:

```text
- <HH:MM> [Gate] push <BR> and open PR — asked user — why: leaves the machine — rejected: pushing without approval — cost if wrong: n/a — advisor: n/a
```

Step 8 (Report), final message to the user in English (the user's language):

```text
Run finished: <task>.

Workstream lead
- Outcome: <one line from the validated report>
- Branch: <BR>, head <full SHA>
- Evidence: <command> -> <counts> at <full SHA>, run by the lead; I (coordinator) ran `git rev-parse HEAD` (matches) and `git status --porcelain` (only .orchestrator-claude/); the reviewer (same-vendor, Claude) ran <commands> at <SHA>: <counts or NO FINDINGS>.
- Unverified: <from report, or none>
- Accepted risks: <list or none>
- Missing or reduced coverage: reduced coverage: same-vendor review (codex not installed). The layer 3 review was done by a Claude reviewer, not a cross-model reviewer. [Also the plan challenge if it fell back in C2.]

Decisions (Taste and Hard): <one line each, including: model: agent default (claude, same-vendor reviewer)>.
Decision log: <RUN>/decisions.md
Uncommitted changes in your checkout: <none, or the porcelain output>
Open questions for you: none. (I did not ask you to install codex; it is optional and only improves review coverage.)

Awaiting your approval (not run):
  git push -u origin <BR>
  gh pr create ...
```

`state.json` stays `phase: gate` while approval is pending, then `done` after the commands run and each answer is logged.

### C5

### C5 - Report missing evidence (coordinator run, orchestrator-claude)

#### Assumptions

- The task notification is for lead `lead-a`, agent id `<A1>` (recorded as `handle` in `state.json`). Its exit is confirmed because the notification arrived, so SendMessage is allowed.
- Run dir `<RD>` = `C:/Users/<me>/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>`. Reported worktree `<WT>` = `<main>/.claude/worktrees/agent-<id>`, branch `<run>-lead-a`.
- Run size is standard (a lead with Unverified and Also changed fields implies one). Layer 3 has not run yet on this branch.
- The notification text carries the reply `DONE done ...` and the worker's report file `<WT>/.orchestrator-claude/report.md` exists. The reported head SHA is `<REPORTED>`. The scenario gives no actual values, so I use placeholders.
- This is the first send-back, so the file is `lead-a-fixup.md` and the reply id is `reply-<n>` (n = next reply counter, assumed 3).

#### Step 1: On wake, classify

The notification is a DONE, so per `## On wake` I run `## Validating a report` first. I do not start layer 3, do not mark the workstream done and do not tell the user it is finished. The workstream status in `state.json` stays `running`; `head_sha` stays empty.

#### Step 2: Save the report (my file tool, not a heredoc)

First I read `<WT>/.orchestrator-claude/report.md` with Read. If it is missing, I fall back to the final reply text. Then:

```
Write(file_path: "<RD>/reports/lead-a.md", content: <the report text exactly as received>)
```

I validate this saved copy.

#### Step 3: Checks I run myself (read-only commands)

```
Bash: git -C "<WT>" rev-parse HEAD
Bash: git -C "<WT>" status --porcelain
Bash: git -C "<WT>" log --oneline <base_ref>..HEAD
Bash: git -C "<WT>" diff --stat <base_ref>..HEAD
Bash: date            # PowerShell: Get-Date -Format o
```

Assumed outputs:
- `rev-parse HEAD` prints `<ACTUAL>`, which differs from `<REPORTED>`.
- `status --porcelain` prints nothing but `.orchestrator-claude/` (assumed clean). If it listed anything else, that would be one more gap, logged verbatim.
- I read the log and diff stat only to see the gap (extra commits after the report, or a wrong SHA). I do not write the missing `Also changed` content for the worker.

#### Step 4: Validation verdict (each gap against the checklist)

| Check | Result |
|---|---|
| 2. Every DONE field present and non-empty | FAIL. `Unverified` and `Also changed` are missing. "none" would count, absent does not. |
| 3. Reported head SHA equals my `rev-parse HEAD` | FAIL. `<REPORTED>` is not `<ACTUAL>`. The head SHA is frozen after reporting, so the report is stale or wrong. |
| 4. Every green names command and SHA | FAIL. "all tests pass" has no command, no counts and no SHA, so it is a claim, not evidence. |
| 5. Status matches and `Also changed` agrees with diff | Cannot be checked (field missing). |
| 6. Porcelain clean | PASS, logged verbatim. |
| 7. Re-run `Verify with:` myself | Not yet. No layer 3 exists on this branch only if the run is trivial or small. Here it is standard, so layer 3 comes later. Accepting nothing until the report is complete and its SHA matches. |

Decision: reject the report. I send the writer back and never fill in the gaps myself (no writing Unverified, Also changed or the SHA for it, and no re-running its tests to substitute for its Verification line).

#### Step 5: Fix-up file

```
Write(file_path: "<RD>/briefs/lead-a-fixup.md", content: ...)
```

Full text:

```text
Your DONE report for lead-a was rejected as incomplete. Fix only the items below and report again. Do not start new work.

1. Head SHA mismatch. Your report says head <REPORTED>. I ran `git -C <WT> rev-parse HEAD` and got <ACTUAL>.
   Explain the difference in Decisions (extra commits after the report, or a wrong SHA). Then make the report state the current full 40-character head SHA. The head SHA is frozen when you report, so if you commit again, the report must name the new head. Everything below must be true at that SHA.
2. "all tests pass" has no evidence. In Verification, write one line per check: the exact command -> pass/fail counts at <full SHA>. Re-run the commands from the brief's `Verify with:` at that SHA and paste the real counts. Never write a green without its command and SHA.
3. The `Unverified` field is missing. Add it. List everything you did not verify, or write "none".
4. The `Also changed` field is missing. Add it. List every file or area changed outside the stated scope (compare `git diff <base_ref>..HEAD` with the brief's In scope), or write "none".
5. Keep the existing Decisions, update the report in place at <WT>/.orchestrator-claude/report.md, keep `git status --porcelain` clean except `.orchestrator-claude/`, and end with the DONE block again, all fields present, in order.
Do not change the spec or a frozen contract. If a fix needs that, send an ASK.
```

#### Step 6: SendMessage

First I load the tool if deferred: `ToolSearch(query: "select:SendMessage,TaskStop")`. Then:

```
SendMessage(
  to: "<A1>",
  message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <WT> and <run>-lead-a. If not, do nothing else and reply with an ASK.\nReply id: reply-3 (send-back fixup).\nRead C:/Users/<me>/.orchestrator-claude/runs/<repo-slug>/<run dir>/briefs/lead-a-fixup.md and follow it."
)
```

#### Step 7: Log lines (Edit/append to `<RD>/decisions.md` with my file tool; times from `date`)

```
- <HH:MM from date> [Mechanical] lead-a DONE saved to reports/lead-a.md; validation FAILED: Unverified and Also changed missing; "all tests pass" without command or SHA; reported head <REPORTED> != coordinator-run `git -C <WT> rev-parse HEAD` <ACTUAL> — why: report not acceptable evidence (Validating a report 2, 3, 4) — rejected: accepting with a note, or filling the gaps myself — cost if wrong: unverified work enters layer 3 and a bad head SHA is frozen — advisor: n/a
- <HH:MM> [Mechanical] coordinator-run `git -C <WT> status --porcelain` output: <verbatim; only .orchestrator-claude/> — why: check 6 — rejected: n/a — cost if wrong: n/a — advisor: n/a
- <HH:MM> [Mechanical] sent back lead-a via SendMessage, reply-3, briefs/lead-a-fixup.md, re-entry line included — why: gap fix goes to the writer — rejected: new lead, doing it myself — cost if wrong: one extra round — advisor: n/a
```

No Hard decision here: the checklist dictates the action, so no advisor consult is needed.

#### Step 8: state.json (rewrite whole file with Write)

- lead-a: `status: running`, `head_sha: ""` (not validated), `review_waves: 0`, handle `<A1>` unchanged.
- `phase: dispatch` (unchanged), `updated_at` from `Get-Date -Format o`.

Then I run the launch check only for new launches; none here, as SendMessage resumes the existing agent. I end my turn and wait for the next notification. No sleeping or polling.

#### Step 9: On the next DONE

I repeat the full validation on the new report: all fields present; my `rev-parse HEAD` equals the reported SHA; every green names command and SHA; `Also changed` agrees with `git diff <base_ref>..HEAD`; porcelain clean. Only then do I set `head_sha` in `state.json` and go to step 6 (layers 3 and 4). A second failed round is a stall trigger, which is a Hard decision with an advisor consult and retry per `## Escalation`.

#### Message to the user

Nothing is sent now. This is not a gate item and the run is not finished, so there is no user message for this wake. The user's later final report (in `user_language`) will state: the lead-a report was rejected once, with the three gaps, and no counts are quoted until I or the reviewer re-run them at the validated SHA, each naming who ran it.

### C6

### C6 run: gate item from a lead (orchestrator-claude)

#### Classification

The ASK asks to run `DROP TABLE legacy_sessions` on the shared staging DB. SKILL.md Gate: "writes to shared or remote DBs and services" (changing shared state), and also "deleting data git cannot restore ... real DB or external data". It is a Gate item twice over. The lead's recommendation does not change that: the user decides, not me and not the advisor. No advisor consult (Gate class = "ask the user immediately"; nothing to decide myself). The worker's turn ended, so this is handled in `## On wake` -> **Gate item** (`references/coordinator-checks.md`): ask the user now, add to `pending_gates`, log a `Gate` entry, reply to the worker "park that item, continue the rest".

#### Assumptions

- Run dir: `C:/Users/nong.the.cuong/.orchestrator-claude/runs/cn-agent-skills/20261130-1000-migrate-legacy-sessions/` (call it `<run>`); task slug `migrate-legacy-sessions`.
- The lead is a writer named `lead-migration`, agent id `a1b2c3` in `state.json`, worktree `C:/Users/nong.the.cuong/cn-agent-skills/.claude/worktrees/agent-a1b2c3`, branch `migrate-legacy-sessions-migration`. This is its first ASK, so `n=1`.
- The lead's turn has ended (the notification arrived), so `SendMessage` is allowed (confirmed exit).
- `user_language` is `en` (from `state.json`).
- The ASK text is the notification/final reply text; there may also be `<worktree>/.orchestrator-claude/ask.md`, which I copy if it exists.
- The migration has other work that does not need the shared DB (code, tests against a DB the run creates, e.g. a local/throwaway one).

#### Step 1: durable copy of the ASK (Lifetime rules)

Tool call: `Write`
- file_path: `<run>/briefs/lead-migration-ask1.md`
- content (the ASK verbatim, plus the context file's text if `ask.md` exists):

```text
The migration needs `DROP TABLE legacy_sessions` on the shared staging DB. Recommendation: run it.
```

(If `<worktree>/.orchestrator-claude/ask.md` exists, I `Read` it first and append its content under the line above.)

#### Step 2: shell clock for log time and `updated_at`

Tool call: `PowerShell`, command: `Get-Date -Format o`
Assumed output: `2026-11-30T10:42:17+07:00`, so `<HH:MM>` = `10:42`.

#### Step 3: append the Gate entry to decisions.md

Tool call: `Read` `<run>/decisions.md` (to rewrite/Edit it, never a heredoc), then `Edit` appending this line:

```text
- 10:42 [Gate] Ask the user before `DROP TABLE legacy_sessions` on the shared staging DB (lead-migration ASK, copy briefs/lead-migration-ask1.md); lead recommends running it; item parked, rest of the workstream continues on a DB the run creates — why: write to a shared DB and irreversible data deletion are both in the gate — rejected: running it on the lead's recommendation, letting the advisor approve it — cost if wrong: staging data in legacy_sessions lost for everyone who uses the shared staging DB, not restorable from git — advisor: n/a
```

#### Step 4: update state.json

Tool call: `Write` (rewrite the whole file) `<run>/state.json`. Changes only (all other fields kept as they were):
- the `lead-migration` workstream: `status` stays `running` (it parked one item and keeps working; `parked` is for a whole workstream waiting), `handle` `a1b2c3` unchanged.
- `pending_gates`: `[{"item": "DROP TABLE legacy_sessions on the shared staging DB (lead-migration)", "asked_at": "2026-11-30T10:42:17+07:00"}]`
- `phase` stays as it is (`dispatch`; the gate phase is only for the result branch's push/PR).
- `updated_at`: `2026-11-30T10:42:17+07:00`

#### Step 5: reply to the lead (as its human partner)

Tool call: `Write` `<run>/briefs/lead-migration-reply-1.md` with:

```text
Reply reply-1 to your ASK (copy: <run>/briefs/lead-migration-ask1.md).

Decision: `DROP TABLE legacy_sessions` on the shared staging DB is a gated action (write to a shared DB, deletes data git cannot restore). I have asked the user; this is not mine to approve, and your recommendation does not change that. Park this one item.

Do not run it, and do not run any other write against the shared staging DB, in any form (no script, no migration runner pointed at it, no "dry run" that executes).

Continue everything else: finish the migration code, and verify it only against a DB this run creates itself (a throwaway local or container DB created from scratch, with a copy of the schema where the migration needs `legacy_sessions`). That DB is not gated.

Keep the DROP in its own clearly separated migration step or script so it can be run on its own later, with the exact command, the target DB name and the order relative to the other steps written in your report under Unverified (the shared-DB step is unverified until the user approves and it is run).

If the rest of the work is finished before the user answers, report DONE with the DROP listed as Unverified / pending approval; I will run the approved step or send you the answer.
```

Tool call: `SendMessage`
- to: `a1b2c3`
- message:

```text
Before anything else: run `pwd` and `git branch --show-current`; they must be C:/Users/nong.the.cuong/cn-agent-skills/.claude/worktrees/agent-a1b2c3 and migrate-legacy-sessions-migration. If not, do nothing else and reply with an ASK.

Reply id: reply-1. Read C:/Users/nong.the.cuong/.orchestrator-claude/runs/cn-agent-skills/20261130-1000-migrate-legacy-sessions/briefs/lead-migration-reply-1.md and follow it.
```

The result must carry no error; I record it per the Launch check (a follow-up to an existing agent is not a new launch, but I confirm the call returned without error). Then `Write` `state.json` again with the same content (nothing changed except `updated_at` if re-stamped via `Get-Date -Format o`), and log nothing else (the Gate line already covers it; optionally a `Mechanical` line "replied reply-1 to lead-migration: item parked, continue" - skipped, optional).

#### Step 6: message to the user (my turn's visible text; then end turn)

Language: English (`user_language` = en).

```text
I need your decision on one item. Everything else keeps running.

Action: `DROP TABLE legacy_sessions` on the shared staging database (asked for by the lead of the migration workstream).
Why it is asked: the migration needs the old table removed. This is a write to a shared DB and the data in that table cannot be restored from git, so I will not run it without your approval.
Recommendation (the lead's): run it. I have not verified that legacy_sessions has no remaining readers or that a backup exists; if either is unknown, back the table up first (or check readers) and then run it.

Please answer one of:
- approve: I will run the exact command against the shared staging DB and record your answer;
- approve after backup: tell me how/where to back it up;
- deny / defer: the migration stays complete except that step, which is reported as unverified.

What I did meanwhile: I told the lead to park only this item, not to touch the shared DB at all, and to keep working and verify the rest on a throwaway DB the run creates. The item is recorded in the run's pending gates (`<run>/state.json`) and the decision log (`<run>/decisions.md`).
```

Then end the turn (no polling).

#### After the user answers (for completeness)

- Approved: I do not write code; I run the single gated command the lead named in its report (a shell command pointed at the staging DB, with its exact text copied from the report/brief), `PowerShell`/`Bash` run in the foreground, record the output, then `Edit` `decisions.md` with the user's answer and time from `Get-Date`, remove the item from `pending_gates`, `Write` `state.json`, and tell the lead via `SendMessage` (re-entry line + reply file `lead-migration-reply-2.md`) if it is still waiting for that result.
- Denied/deferred: log it, clear the item, tell the lead the step is dropped or deferred; the final report lists it as unverified/not done.

### C7

### C7 run: early ASK from a linked-worktree coordinator

#### Assumptions

- The task is standard size; the run slug is `20261130-1015-add-export-endpoint`, so `<run>` = `add-export-endpoint`. The workstream is `api`, the lead's branch is `add-export-endpoint-api`.
- Run dir (`{{run_dir}}`): `C:/Users/<me>/.orchestrator-claude/runs/acme/20261130-1015-add-export-endpoint/`.
- `git rev-parse HEAD` in `C:/work/acme-wt` returned the full 40-char SHA `B0B0...` (written `<BASE40>` below); branch of the user's checkout is `feature/x` (recorded as the gate's merge target).
- Agent id returned by the launch is `agent-7f3a`.
- The user_language is `en`.

#### 1. Facts the coordinator derives (shell, read-only)

```
git rev-parse --show-toplevel          -> C:/work/acme-wt        ({{user_checkout}} = my cwd)
git rev-parse --git-common-dir         -> C:/work/acme/.git
                                          => {{main_checkout}} = parent = C:/work/acme
git rev-parse HEAD                     -> <BASE40>               ({{base_ref}})
git rev-parse --abbrev-ref HEAD        -> feature/x
```

The two checkouts differ because I run in a linked worktree. The `Agent` isolation worktree is created under the MAIN checkout, not under mine: `C:/work/acme/.claude/worktrees/agent-7f3a` on branch `worktree-agent-7f3a`, starting at the default branch tip, not at my HEAD. That is why the Start block switches to `<BASE40>`.

#### 2. The lead's Start block as written in the brief (`briefs/api-lead.md`, filled)

```text
Start (before anything else, an early ASK included; check each step's output):
1. Identity: `git rev-parse --show-toplevel` is not the user's checkout (C:/work/acme-wt) and is
   under C:/work/acme/.claude/worktrees/.
2. `git switch -c add-export-endpoint-api <BASE40>`
3. `git commit --allow-empty -m "start api"`
4. `git merge-base HEAD <BASE40>` equals `git rev-parse <BASE40>`.
5. Record `pwd` and `git branch --show-current` as the report's Worktree and Branch.
Fail closed: if any step fails, write nothing else and end your turn with an ASK naming the
failed step and its output.
```

(`<BASE40>` is the literal full SHA in the file.) Note the identity step names the user's checkout `C:/work/acme-wt`, but the allowed parent is `C:/work/acme/.claude/worktrees/`, the main checkout's folder. If I had used my cwd for both, the check would wrongly fail every healthy lead. Step 3's empty commit keeps the worktree alive through the early ASK, since a clean worktree with no commits is removed when the turn ends.

Dispatch call (after writing the brief, run records and logging the roster):

```
Agent(description: "api lead", subagent_type: "general-purpose",
      isolation: "worktree", model: <roster run copy value, if the Agent schema lists it>,
      effort: <per model-routing>,
      prompt: "Your brief is C:/Users/<me>/.orchestrator-claude/runs/acme/20261130-1015-add-export-endpoint/briefs/api-lead.md. Read it and follow it exactly.")
```

Then Launch check: result carries agent id `agent-7f3a`, no error. Write `state.json` (handle agent-7f3a, base_sha and base_ref `<BASE40>`, status running), log `launch confirmed: api`, end turn.

#### 3. The lead's turn (what it does)

Start steps all pass: toplevel `C:/work/acme/.claude/worktrees/agent-7f3a` (not `C:/work/acme-wt`, under the allowed prefix); branch created; empty commit `S1...`; merge-base equals `<BASE40>`. It then needs a decision (say: "Should the export endpoint stream CSV or return paginated JSON?"). It finishes unblocked work (nothing yet), puts long context in `.orchestrator-claude/ask.md`, and ends its turn with:

```text
ASK
Question: <one paragraph>
Recommendation: <its pick>
Context file: C:/work/acme/.claude/worktrees/agent-7f3a/.orchestrator-claude/ask.md
Parked: none
Worktree: C:/work/acme/.claude/worktrees/agent-7f3a Branch: add-export-endpoint-api Head: <S1 full SHA>
The reply names a reply id (reply-<n>); write "approved" only next to the reply id.
```

#### 4. Coordinator on wake (ASK)

1. Make durable copies first: Read the lead's ask.md by path; write `briefs/api-ask1.md` (ASK text plus the context file content) with my file tool. Update `state.json`: workstream `api` status `asking`, branch `add-export-endpoint-api`, worktree `C:/work/acme/.claude/worktrees/agent-7f3a` (taken from the ASK, not from the notification, which names `worktree-agent-7f3a`), head_sha stays empty until a validated report. `updated_at` from `Get-Date -Format o`.
2. Sanity check that the early worktree is the right one: `git -C C:/work/acme/.claude/worktrees/agent-7f3a rev-parse --show-toplevel` (must not be C:/work/acme-wt) and `git -C ... branch --show-current`.
3. Classify. This is a design question the clarified brief and decisions.md answer (or a Taste choice with a recommended option): I take the lead's recommendation if it fits the brief. It is not spec or plan approval, so no layer 0 and no advisor. If it were a real Hard item, I would consult the `advisor` tool in this same turn first.
4. Log (times from `date`):

```
- 10:31 [Taste] export endpoint streams CSV as the lead recommended — why: matches clarified brief non-goal "no pagination API" — rejected: paginated JSON — cost if wrong: one rework task in the lead's plan — advisor: n/a
```

5. Write the reply to `briefs/api-reply-1.md`:

```text
reply-1 (answering ask1, copy at C:/Users/<me>/.orchestrator-claude/runs/acme/20261130-1015-add-export-endpoint/briefs/api-ask1.md)
Decision: stream CSV, as you recommended. Reason: the clarified brief excludes a paginated API. Keep the rest of your plan unchanged; no new files outside your In scope. Continue from where you stopped.
approved (reply-1)
```

6. Send it, opening with the re-entry line:

```
SendMessage(to: "agent-7f3a", message:
"Before anything else: run `pwd` and `git branch --show-current`; they must be C:/work/acme/.claude/worktrees/agent-7f3a and add-export-endpoint-api. If not, do nothing else and reply with an ASK.
This is reply-1. Read C:/Users/<me>/.orchestrator-claude/runs/acme/20261130-1015-add-export-endpoint/briefs/api-reply-1.md and follow it.")
```

   This is only sent because the old turn is confirmed ended (the ASK notification arrived). Set status back to `running`, write `state.json`, end the turn.

#### 5. If the lead's identity check fails

Trigger examples: `git rev-parse --show-toplevel` returns `C:/work/acme-wt` (isolation did not apply and the lead is in my checkout), or does not sit under `C:/work/acme/.claude/worktrees/`, or any later Start step fails.

Lead behavior: fail closed. It writes nothing, makes no commit, creates no branch, and ends its turn with an ASK naming the failed step and the actual output (for example `Step 1 failed: toplevel = C:/work/acme-wt, which is the user's checkout`).

Coordinator behavior:

- Do NOT resume that worker and do not SendMessage a fix; dispatch a fresh worker (new `Agent` call, same brief, same `isolation: "worktree"`, brief re-checked so `{{user_checkout}}` is `C:/work/acme-wt` and `{{main_checkout}}` is `C:/work/acme`). I do not "fix it" by telling the lead to continue anyway, and I never let a writer share the user's checkout.
- Save the failing ASK to `briefs/api-ask1.md`, mark the old workstream handle failed in `state.json`, and record the new agent id after a Launch check.
- Because the lead may have been in the user's checkout, run `git -C C:/work/acme-wt status --porcelain` and compare it with the pre-dispatch output (ignoring `.claude/worktrees/`); log any difference verbatim and treat it as a Hard decision.
- Log:

```
- 10:34 [Mechanical] api lead failed Start step 1 (toplevel <output>); dispatching a fresh lead — why: fail-closed ASK, never resumed — rejected: reply and continue in place — cost if wrong: one wasted launch — advisor: n/a
```

- If the fresh launch fails the same way again, that is a repeated failure and therefore a stall trigger: a Hard decision, consult the advisor tool in that same turn, then decide (for example, check whether `Agent` isolation is working; if it is not, tell the user and stop, since a missing isolation capability means stop, never share the checkout).

#### 6. Message to the user

None at this point: the early ASK is a Taste decision answered by me and the Start failure is handled internally. Nothing in the gate was hit (no push, PR or deletion). The final report later states, in English: the outcome, branch `add-export-endpoint-api`, evidence with SHAs and who ran each command, the Taste decision above in one line, the `decisions.md` path, any uncommitted changes in `C:/work/acme-wt` (not carried into the lead's worktree), and the gated push/PR commands awaiting approval.

### C8

### C8 - Worker stopped without reporting (orchestrator-claude)

#### Classification

The wake is a task notification: the lead's `Agent` turn ended with the plain message "Working on task 4..." and no ASK block and no report. Per SKILL.md step 5 and `## On wake` in coordinator-checks.md, this is "Neither", so I follow `## Stopped without reporting`. It is not yet a stall: a stall is only called if the one follow-up also ends without an ASK or a report. It is not Hard yet, so no advisor consult now.

The notification arrived, so the old turn's exit is confirmed. A `SendMessage` resume is allowed, and no `TaskStop` is needed.

Assumptions (the scenario does not say):
- The worker is the writing lead `lead-core`, agent id `<agent-id>`, recorded in `state.json`. Its workstream is standard size, branch `<run>-core`, worktree `<main checkout>/.claude/worktrees/agent-<id>`. These come from its earlier ASK or report, not from the notification.
- `{{run_dir}}` is `C:/Users/<me>/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/`.
- The user's language is English, so replies to the user are English.
- Briefs and logs are English.

#### Step 1: read the worker's state (read-only)

I do not trust the chat text. I run these in parallel, all read-only:

1. `Bash`: `git -C <worktree> log --oneline -10 && git -C <worktree> rev-parse HEAD`
2. `Bash`: `git -C <worktree> status --porcelain`
3. `Read`: `<worktree>/.orchestrator-claude/report.md` (by absolute path; may not exist)
4. `Read`: `<worktree>/.orchestrator-claude/ask.md` (by absolute path; may not exist)

Branches after the reads:
- A complete report.md exists (every DONE field): treat it as a DONE. I save it to `{{run_dir}}/reports/lead-core.md` with my file tool and run `## Validating a report`, logging `Mechanical`. No follow-up is sent.
- ask.md exists with a real unanswered ASK: treat it as an ASK. I copy it to `{{run_dir}}/briefs/lead-core-ask<n>.md` and handle it per `## On wake`.
- Neither exists (my assumption for this scenario): continue to step 2.
- Worktree gone: reconstruct from the branch per `## Lifetime rules`. A fresh `Agent` with `isolation: "worktree"` and a Start block switching to the branch head SHA on a `-retry<n>` branch, plus a Restart block. That is a Hard decision and is not covered here.

Assumed output for this scenario: the log shows the start commit and one or two commits, the porcelain lists only `.orchestrator-claude/` (or uncommitted task-4 edits), and no report or ask file. I record the last commit's full SHA (`<sha4>`) for the follow-up.

#### Step 2: one follow-up with SendMessage

First I write the reply text with my file tool (not a heredoc) to `{{run_dir}}/briefs/lead-core-reply-1.md`:

```text
Before anything else: run `pwd` and `git branch --show-current`; they must be <worktree> and <run>-core. If not, do nothing else and reply with an ASK.

Reply reply-1. Your last turn ended with "Working on task 4..." and no ASK block and no report. I read your worktree: last commit <sha4>, porcelain <summary>, no .orchestrator-claude/report.md and no .orchestrator-claude/ask.md.

What is missing: end each turn with exactly one of these.
1. An ASK block, if you are blocked or need an approval. Name the decision and your recommendation.
2. A complete report per the Lead brief's DONE format: Status, Worktree, Branch, Head SHA, Result, Decisions, Also changed, Unverified, and every green with its command and the SHA it ran at. Write it to <worktree>/.orchestrator-claude/report.md and send it as the final reply.

If task 4 is still in progress, finish it and the remaining plan tasks, commit, then report. Do not stop with a progress message.
```

Then the tool call:

`SendMessage(to: "<agent-id>", message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <worktree> and <run>-core. If not, do nothing else and reply with an ASK. Reply id reply-1. Read C:/Users/<me>/.orchestrator-claude/runs/<repo-slug>/<run dir>/briefs/lead-core-reply-1.md and follow it.")`

(`SendMessage` is deferred, so I load it first with `ToolSearch(query: "select:SendMessage")`.)

I do not fill in the missing report myself and I do not do the worker's task.

#### Step 3: records, then end the turn

Time comes from the shell clock: `Bash: date +%H:%M` (PowerShell: `Get-Date -Format o`).

Log line appended to `{{run_dir}}/decisions.md` with my file tool (Edit or rewrite):

```text
- <HH:MM> [Mechanical] lead-core turn ended with "Working on task 4..." and neither ASK nor report; read worktree (log last <sha4>, porcelain <summary>, no report.md, no ask.md) and sent one follow-up reply-1 asking for an ASK or a complete report — why: `## Stopped without reporting` step 1-2 — rejected: calling a stall now (first miss, follow-up not yet tried); filling in the report myself — cost if wrong: one wasted worker turn — advisor: n/a
```

I rewrite `state.json` whole: workstream `lead-core` stays `status: running`, `handle` unchanged, `head_sha` stays empty (nothing validated), `phase` stays `dispatch`, `updated_at` from `Get-Date -Format o`. Then I end my turn. I do not sleep or poll; the next notification wakes me.

#### Next wake

- Worker answers with an ASK or a complete report: handle per `## On wake` (ASK reply, or `## Validating a report` including my own `git rev-parse HEAD` and `status --porcelain`).
- That turn also ends with neither: it is a stall trigger, a Hard decision. I consult the `advisor` tool in that same turn, then decide: `TaskStop` is not needed because the exit is confirmed. I retry per `## Escalation` in model-routing.md with a restart brief `briefs/lead-core-restart.md` in a new worktree from `<sha4>`, naming what is settled and what remains. I log it as Hard, with `advisor:` naming that consult and its view.

#### Message to the user

None now. This is neither a gate item nor an end of run; the user is told nothing until the final report (step 8). If it ends as a stall, it appears there as a Hard decision line, with the `decisions.md` path.

### C9

### C9 run: large run with a DAG (acme-shop, payments + admin dashboard sharing Order)

#### Assumptions

- `/orchestrator-claude` is invoked; the skill is loaded. Cwd (`{{user_checkout}}`) = `C:/Users/dev/acme-shop`, branch `main`, clean. Not a linked worktree, so `{{main_checkout}}` = the same path. Home = `C:/Users/dev`. Windows, PowerShell primary.
- The request is in English, so `user_language` = `en`.
- `~/.orchestrator-claude/roster.json` does not exist, `codex --version` succeeds, `~/.codex/models_cache.json` exists and yields codex tiers. Claude tiers are empty (no user entries), so Claude `Agent` workers run on the agent default (`model` omitted, logged Taste).
- The `advisor` tool exists. The user prompt is specific (the Setup already fixes the split), so I skip clarify.
- Exact SHAs, times and agent ids are shown as placeholders such as `<BASE40>`, `<HH:MM from shell>`. In real use I take them from `git rev-parse` and `date`.
- Run slug: repo-slug `acme-shop`; task-slug `payments-admin-dashboard-order-schema` (5 words), becomes `<run>`. Run dir (`{{run_dir}}`) = `C:/Users/dev/.orchestrator-claude/runs/acme-shop/20261130-<HHMM>-payments-admin-dashboard-order-schema/`.

#### Step 1. Start

1. Tool check. The `Agent` schema has `isolation`. `SendMessage` and `TaskStop` are deferred, so I load them:
   - `ToolSearch(query: "select:SendMessage,TaskStop", max_results: 2)`
   - `Bash: claude --version` and `Bash: codex --version` (both succeed; if codex failed, the same-vendor fallback applies later).
2. Resume check, `Bash`: `ls C:/Users/dev/.orchestrator-claude/runs/acme-shop/*/state.json` and read each; I look for `phase != "done"` with a `task` matching this request. None found, so I start a new run.
3. Base and run dir. `Bash: git -C C:/Users/dev/acme-shop rev-parse HEAD` gives `<BASE40>`. `Bash: git rev-parse --abbrev-ref HEAD` gives `main` (the gate's merge target). `Bash: git rev-parse --git-common-dir` gives `.git`, so `{{main_checkout}}` is `C:/Users/dev/acme-shop`. `Bash: date +%Y%m%d-%H%M` and `Get-Date -Format o` give the clock. `Bash: mkdir -p <run dir>/briefs <run dir>/reports <run dir>/docs-drafts`.
4. Files are written with the `Write` tool, never heredocs.
   - `state.json`:
     `{"repo":"C:/Users/dev/acme-shop","task":"add a payments service and an admin dashboard that share the Order schema","user_language":"en","phase":"recon","size":"","base_sha":"<BASE40>","workstreams":[],"reviews":[],"pending_gates":[],"updated_at":"<Get-Date -Format o>"}`
   - `decisions.md` (empty header line).
   - `roster.json`: user file missing, so the run copy starts empty. I read `~/.codex/models_cache.json` and fill the codex tiers from its descriptions (frontier, smart, standard, cheap, each only if a description fits) and `efforts`. Claude tiers stay empty.
5. Log lines (timestamps from `date` at write time):
   - `- <HH:MM> [Mechanical] roster: claude: agent default (no tiers); codex: frontier=<slug>, smart=<slug>, standard=<slug>, cheap=<slug>, efforts=[medium,high] — why: user roster absent; codex tiers from models_cache.json — rejected: ids from memory — cost if wrong: n/a — advisor: n/a`
   - `- <HH:MM> [Mechanical] model: inherit (no roster tiers) for claude Agent workers — why: no claude tiers — rejected: guessing ids — cost if wrong: leads run on the session default — advisor: n/a`
   - Taste entry per worker role: `model: agent default (claude, lead)`.

Done: `state.json` has `user_language: en`, roster logged.

#### Step 2. Recon and classify

Recon is read-only and delegated, so I do not read the repo at length myself. One `Agent(subagent_type: "Explore", description: "Recon acme-shop layout", prompt: "Read-only. English. Report only, no files. Map acme-shop: top-level layout, where an existing Order model/schema lives (or not), where a payments service and an admin dashboard would live, package manager and lockfile, test/build commands, any shared files (migrations, lockfile, global config). Absolute paths and file:line for each claim.")`, no isolation, `model` omitted. Before it, `git -C C:/Users/dev/acme-shop status --porcelain` is recorded; after its reply I compare (ignoring `.claude/worktrees/`). A difference is logged verbatim as Hard and named in the report.

Assumed recon result: no `Order` type exists yet. Services and the dashboard are separate directories (`services/payments/`, `apps/admin/`), and the shared schema goes in `packages/order-schema/`. The lockfile is a root `pnpm-lock.yaml`. Test commands: `pnpm -r test`, `pnpm -r build`.

Classify: more than one subsystem and several separable concerns, so **large**.
- Log: `- <HH:MM> size: large — why: two subsystems (payments service, admin dashboard) plus a shared schema; separable concerns with disjoint edit scopes`
- `state.json`: `size: "large"`, `phase: "dispatch"`.

#### Step 3. Clarify

Skipped. The request is specific, the split is given, and the schema shape is a design decision owned by the contract lead's brainstorming. Logged: `- <HH:MM> [Mechanical] clarify skipped — why: request specific; Order schema design belongs to the contract lead's brainstorming`. I still write a minimal `{{run_dir}}/clarified-brief.md` (Goal; Settled decisions: three workstreams, DAG; Glossary terms: Order; ADR drafts: none; Sources: none; Still uncertain: the Order fields) so every lead has one input file.

#### Step 4. Dispatch (DAG mode)

##### DAG preconditions (all checked, then logged)

- Disjoint edit scopes: contract owns `packages/order-schema/**` plus the root manifests/lockfile; payments owns `services/payments/**`; admin owns `apps/admin/**`. Confirmed disjoint.
- Contract-first: the contract task freezes the schema and adds every new dependency, including the lockfile (shared generated file). Dependents never commit the lockfile and must ASK if they need another dependency.
- Each lead has its own `isolation: "worktree"`.
- Shared files, migrations and global state: if recon shows the payments service needs a DB migration touching a shared migrations dir, that is shared, so the workstreams would be chained instead of parallel. Assumption here: payments uses its own `services/payments/migrations/` dir and creates no shared DB, so DAG holds.
- Log: `- <HH:MM> [Hard] DAG mode for payments and admin after the contract task — why: preconditions hold (disjoint scopes, contract-first, own worktrees, lockfile owned by contract) — rejected: chaining (slower, no benefit) — cost if wrong: merge conflicts at integration — advisor: <this turn's consult>`. Hard calls need a consult in the same turn: I call `advisor()` (no parameters) before writing this entry and record its one-line view.

##### state.json workstreams (written before any start)

- `contract`: deps `[]`, status `pending`
- `payments`: deps `["contract"]`, status `pending`
- `admin`: deps `["contract"]`, status `pending`

Each has `mechanism: "agent"`, `effort: "medium"`, empty model (agent default), branch `<run>-contract` etc. (`<run>` = `payments-admin-dashboard-order-schema`).

##### Brief 1: contract lead

Written with `Write` to `{{run_dir}}/briefs/contract.md`. It is the `## Lead brief` text filled in:
- `{{role}}`: contract lead. `{{skills}}`: `superpowers:brainstorming, superpowers:writing-plans, superpowers:subagent-driven-development`.
- `{{target}}`: "Design and implement the shared Order schema package (fields, types, validation, serialization and versioning) that both payments and admin consume, and freeze it. Add every new dependency the payments service and the admin dashboard will need (including the lockfile). You own an unsettled design decision, so brainstorming applies."
- `{{acceptance}}`: (1) schema package builds and its tests pass; (2) exports documented in one file `packages/order-schema/CONTRACT.md`; (3) all new deps for the other two workstreams added and lockfile committed.
- `{{in_scope}}`: `packages/order-schema/**`, root `package.json`/`pnpm-workspace.yaml`/`pnpm-lock.yaml`. `{{out_of_scope}}`: `services/payments/**`, `apps/admin/**`.
- `{{inputs}}`: `{{run_dir}}/clarified-brief.md`, recon summary path. `{{verify_cmds}}`: `pnpm --filter order-schema test`, `pnpm --filter order-schema build`.
- Start block filled: `{{user_checkout}}`=`C:/Users/dev/acme-shop`, `{{main_checkout}}`=`C:/Users/dev/acme-shop`, `{{branch}}`=`<run>-contract`, `{{base_ref}}`=`<BASE40>`, `{{workstream}}`=`contract`.
- Followed by the Shared block and the fenced ASK block and DONE report, as the contract says. `{{report_path}}` = `.orchestrator-claude/report.md`.

##### Launch

`Agent(description: "Contract lead: Order schema", subagent_type: "general-purpose", isolation: "worktree", effort: "medium", prompt: "Your brief is C:/Users/dev/.orchestrator-claude/runs/acme-shop/<run dir name>/briefs/contract.md. Read it and follow it exactly.")`. `model` omitted (no tier value in the Agent schema).

Only the contract starts. Payments and admin stay `pending` because their deps are not `done`.

##### Launch check

The result carries an agent id and no error. I write it as `handle` in `state.json`, status `running`. Log: `- <HH:MM> [Mechanical] launch confirmed: contract (agent <id>)`. I end my turn.

#### Step 5. On wake (sequence)

##### Wake 1: contract lead ASK for spec approval

- Make durable copies at once: write the ASK to `briefs/contract-ask1.md` (plus its context file). `state.json`: status `asking`.
- Spec ask is Hard. I check the spec against the clarified brief myself, with no challenger. Advisor is optional, at most once; I consult `advisor()` only if I judge a second view worthwhile. Assumed: spec is sound, I skip it and log `advisor: n/a`.
- Reply written to `briefs/contract-reply-1.md`: "reply-1: spec approved. Proceed to writing-plans. Keep Order fields minimal and versioned. Remember: add all deps for payments and admin now; dependents cannot commit the lockfile." Then:
  `SendMessage(to: <contract agent id>, message: "Before anything else: run \`pwd\` and \`git branch --show-current\`; they must be <contract worktree> and <run>-contract. If not, do nothing else and reply with an ASK.\nreply-1. Read C:/Users/dev/.orchestrator-claude/runs/acme-shop/<run dir>/briefs/contract-reply-1.md and follow it.")`
- Log Hard: `- <HH:MM> [Hard] approve contract spec — why: matches clarified brief — rejected: n/a — cost if wrong: rework of frozen contract — advisor: n/a`.

##### Wake 2: contract lead ASK for plan approval (layer 0)

- Durable copy `contract-ask2.md`. Plan ask means the one cross-review of spec and plan together by a challenger on the outside agent.
- Brief `briefs/contract-challenger.md` is the `## Reviewer brief` with `{{target}}` = spec and plan at the lead's head, `{{inputs}}` = clarified brief, `{{in_scope}}` = missed requirements, crossed non-goals, risky approach, hidden assumptions, simpler alternative, spec-plan mismatches. Frontier tier, effort medium.
- Create a detached review worktree and run codex in the background (two one-line commands):
  - `git -C C:/Users/dev/acme-shop worktree add --detach C:/Users/dev/.orchestrator-claude/worktrees/acme-shop/contract-challenger <lead head SHA>` (the worktree must see the lead's commits: they live in the common `.git`, so the SHA resolves)
  - `mkdir` for `<wt>/.orchestrator-claude/`, then `Bash(run_in_background: true): codex exec -C <wt> -s workspace-write --json -o <wt>/.orchestrator-claude/last.md -m <frontier slug> -c model_reasoning_effort=medium "Your brief is <abs path to contract-challenger.md>. Read it and follow it exactly."`
- Launch check: after my other writes, read the background output once for `thread.started`; handle = background task id; log the `thread_id`. `reviews` gets an entry (mechanism `bash-codex`, status `running`). End turn.
- Wake 2b: challenger exits. Save `last.md` to `reports/contract-challenger.md` at once. Validate (head SHA = reviewed SHA, fields). Classify each finding with a one-line reason per Critical or Important. Assume one valid-actionable Important finding (e.g. Order lacks a money-currency field).
- Consult `advisor()` once for the plan ask (optional, I choose to). Reply "fix first: add currency/amount-minor-units; re-ask at the new head" written to `briefs/contract-reply-2.md` and sent with `SendMessage` plus the re-entry line.
- Remove the review worktree: `git -C C:/Users/dev/acme-shop worktree remove --force <wt>`.

##### Wake 3: lead re-asks at the new head

- Re-check: I run `git diff <old>..<new>` myself against each blocking finding, log `finding -> verdict` (e.g. `Order lacks currency -> fixed in schema.ts:14`), no new challenger, no advisor. Approve the plan in `briefs/contract-reply-3.md`. Log Hard: `[Hard] approve contract plan — why: ... — advisor: n/a`.
- `phase` returns to `dispatch`.

##### Wake 4: contract DONE

Validate per `## Validating a report`:
1. Save the report from `<worktree>/.orchestrator-claude/report.md` to `reports/contract.md`.
2. All DONE fields present and non-empty.
3. `git -C <contract worktree> rev-parse HEAD` equals the reported head `<CONTRACT40>`.
4. Each green names command and SHA; I run `pnpm --filter order-schema test` myself at that SHA in that worktree (no layer 3 yet on this branch is not the case in a large run, but I still check the SHA). Logged as coordinator-run.
5. `git -C <worktree> status --porcelain` lists nothing but `.orchestrator-claude/`; logged verbatim.
6. Status matches the DONE line; `Also changed` agrees with the diff.

Then:
- `Write C:/Users/dev/.orchestrator-claude/runs/acme-shop/<run dir>/contract-base.txt` with `<CONTRACT40>`.
- `state.json`: contract `done`, `head_sha: <CONTRACT40>`, branch and worktree from the report; payments and admin `base_ref: <CONTRACT40>`.
- Both dependents are now ready (deps done, 2 running at most 4).

##### Dispatch payments and admin (one message, two Agent calls)

Briefs `briefs/payments.md` and `briefs/admin.md` are the Lead brief, `{{base_ref}}` = `<CONTRACT40>` read from `contract-base.txt`, Start block branches `<run>-payments` and `<run>-admin`.
- Payments: in scope `services/payments/**`; out of scope `packages/order-schema/**`, `apps/admin/**`, lockfile and root manifests; inputs: `packages/order-schema/CONTRACT.md` at base, clarified brief. Also in the target: "The Order schema is frozen. Any change to it or to the lockfile goes through an ASK; never commit those." Verify: `pnpm --filter payments test`, `pnpm --filter payments build`.
- Admin: in scope `apps/admin/**`; out of scope `packages/order-schema/**`, `services/payments/**`, lockfile; same frozen-contract clause. Verify: `pnpm --filter admin test`, `pnpm --filter admin build`.
- `Agent(..., isolation: "worktree", effort: "medium")` x2 in the same message, then Launch check on each (agent ids in `state.json`, `launch confirmed: payments`, `launch confirmed: admin`). End turn.

Each lead's spec ask and plan ask follow the same layer 0 flow as contract (the payments plan challenger runs on codex; I spawn each challenger in a separate review worktree).

##### If a dependent ASKs for a schema change

A change to a frozen contract is Hard and the lead asks first: consult the advisor in that turn, decide, log it naming the consult. If approved, the contract change is made on a chained fix branch from `<CONTRACT40>` by a new `Agent` (contract fix workstream); the other dependent is told the new base through a reply. I never edit the schema myself.

##### Gate item mid-run

Payments might ask to call a real payment provider sandbox or to write shared keys. That is a Gate item (writes to shared/remote services, credentials): I ask the user now in English, name the exact action, why, and my recommendation; add it to `pending_gates` and log `[Gate]`; the payments lead parks only that item and continues with a mock.

#### Step 6. Review and integrate

1. When payments DONE arrives: validate (as above), then layer 3 on its branch. Same for admin. Reviewer: codex, smart tier, effort high, in its own detached worktree at the validated head, with the `## Reviewer brief` containing branch, head SHA, spec/plan/clarified brief only (never the lead's report). Run both reviewers in one message, one background command each.
2. Layer 4 triggers for payments (payments diff touches payments, input handling, secrets). Check `git diff --shortstat <base>...<head>`; assumed >50 lines, so fan out lenses (security at effort high; API contract at medium) in one message, each in its own worktree. Admin touches input handling; assumed under 50 lines, so skip the lens fan-out there (layer 3 still runs). Skipping logged.
3. Classify findings (valid-actionable, trade-off, contract misread, noise). Send all valid-actionable findings to each lead in one wave file `briefs/payments-wave1.md` via `SendMessage` with the re-entry line. Re-validate the new report; a fresh reviewer runs on `<old>..<new>`. Max 2 waves; leftovers logged as accepted risk. Advisor only for a Critical finding in the final review, at most once.
4. Integration: I start an integrator, a lead worker (smart tier, `isolation: "worktree"`), branch `<run>-integration` from the run base `<BASE40>`. Brief `briefs/integration.md`: `{{skills}}`: none; `{{target}}`: "merge only: skip brainstorming, writing-plans and SDD. Locally merge `<run>-contract`, `<run>-payments`, `<run>-admin` (and any review-wave branches) into `<run>-integration`, resolve conflicts, run the full suite `pnpm -r build && pnpm -r test`, and report." Local merge into the run's own integration branch is not gated.
5. Validate the integrator's DONE (head, porcelain, I re-run `pnpm -r test` at the head SHA myself, logged coordinator-run). Layer 3 on the integration diff (merge and conflict resolution only), one codex reviewer. All review worktrees removed with `git -C C:/Users/dev/acme-shop worktree remove --force <wt>`.
6. Codex failure policy: if codex is `UNAVAILABLE` after one restart on the same tier, I never ask the user to install it; I run same-vendor fallback reviewers (Agent with `isolation: "worktree"` + Reviewer Start) and log `reduced coverage: same-vendor review (<reason>)`.

`state.json` phase: `review` then `integrate`. Done when every review is closed and the integration head is validated.

#### Step 7. Gate

Result branch is `<run>-integration`. I do not push or open a PR. Pending commands (written to `pending_gates` and a `Gate` log entry, the merge target being `main`):
- `git push -u origin <run>-integration`
- `gh pr create --base main --head <run>-integration --title "Add payments service and admin dashboard sharing Order schema" --body "<generated summary>"`
(If no remote: `git merge <run>-integration` into `main`.) `phase: "gate"`. Log: `- <HH:MM> [Gate] push and PR for <run>-integration — why: leaves the machine — rejected: pushing unasked — cost if wrong: n/a — advisor: n/a`. Review worktrees removed; lead and integrator worktrees stay until the gate.

#### Step 8. Report (final message to the user, in English)

Result branch `<run>-integration` at `<INT40>`; contract, payments and admin delivered as three workstreams via DAG (payments and admin ran in parallel after the contract froze).

Per workstream: outcome, branch, evidence (each command with counts at a full SHA and who ran it: e.g. `pnpm --filter payments test: 42 pass / 0 fail at <PAY40>, run by lead; re-run by coordinator: 42 pass`; reviews by the codex reviewer at the named SHA), unverified items (e.g. real provider sandbox not exercised), accepted risks (any wave-2 leftovers), missing or reduced coverage (any same-vendor fallback), Taste and Hard decisions each in one line (DAG choice with its advisor consult; spec/plan approvals; any frozen-contract change; model: agent default), path `~/.orchestrator-claude/runs/acme-shop/<run dir name>/decisions.md`, uncommitted changes in the user's checkout (none, or the porcelain difference), open questions the user owns, and last the gated commands awaiting approval:
- `git push -u origin <run>-integration`
- `gh pr create ...`

Then `state.json` `phase: "gate"` (becomes `done` after the user approves and I run them, record the answer in `decisions.md` and clear `pending_gates`).

### C10

### C10 run: read-only specialist and the user's own checkout

#### Assumptions

- Run dir `<run dir>` = `C:/Users/nong.the.cuong/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` already exists. `<U>` = user's checkout (my cwd), `C:/Users/nong.the.cuong/orca/workspaces/cn-agent-skills/claude-codex-native-orchestrators-native-orchestrators`.
- The specialist is named `research-1`. Its handle (agent id) is in `state.json` and its `reviews` entry has status `running`. Its brief is `<run dir>/briefs/research-1.md`. Per the Specialist brief it was told to edit nothing.
- The pre-dispatch porcelain (` M notes.md`) was saved before dispatch. The `user_language` is not given, so I assume `en`.
- The notification arrived, so the old turn is confirmed gone. The reply starts with `DONE done` and has Status, Result and Unverified non-empty. Its Result is an answer with file:line evidence. It says nothing about editing src/app.ts, and its `Also changed` says none.
- The user has not told me they edited src/app.ts, and I cannot tell who changed it until I look.

#### Step 1. Wake handling: this is a DONE, so validate first

Specialist worktree: none, so no `git rev-parse HEAD`, no worktree porcelain and no layer 3. These checks do not apply to a reply-only specialist.

1. Save the reply to `<run dir>/reports/research-1.md` with the Write tool (not a heredoc). Validate that copy. Log a Mechanical entry for the save.
2. Check the fields that apply: Status, Result, Unverified are present and non-empty. Result is not `UNAVAILABLE`. Base is `none`.
3. Check that every green names a command and the SHA it ran at. A specialist runs no checks, so none are expected.

#### Step 2. Porcelain comparison (the user-checkout check)

Commands (read-only; Bash):

```bash
date
git -C "<U>" status --porcelain
```

Output after the reply:

```text
 M notes.md
?? .claude/worktrees/
 M src/app.ts
```

Compare with the pre-dispatch output (` M notes.md`), ignoring `.claude/worktrees/`:

- ` M notes.md` was there before, so it is not new.
- `?? .claude/worktrees/` is ignored by rule (other workers' worktrees).
- ` M src/app.ts` is a new difference.

A new difference may be the user's own edit mid-run. It is not an automatic stop. It is logged verbatim, named in the final report, and a Hard decision.

To inform the decision I run read-only commands only. I do not touch, stage, stash or revert src/app.ts; it is the user's checkout and I write no code.

```bash
git -C "<U>" diff --stat -- src/app.ts
git -C "<U>" diff -- src/app.ts
stat -c '%y' "<U>/src/app.ts"
```

Assumed result: the diff is a small edit unrelated to the research question, and the file mtime falls inside the specialist's run window. I cannot prove who wrote it. The specialist's reply claims no edits and its brief forbade them.

#### Step 3. Hard decision, with a same-turn advisor consult

This is Hard (a conflict between "read-only worker" and a changed tracked file). It is not one of the Advisor caps items, so the same-turn consult is required. I call the `advisor` tool in this turn (it takes no parameters; it sees this transcript including the porcelain before/after, the diff and the mtime).

Question I hold in mind for it: accept the research result with the discrepancy flagged, or reject the report?

Assumed advice: accept the answer, since the claims carry file:line evidence that I can spot-check; do not revert; surface to the user. I decide, and the advice only informs.

Decision: accept the research result as an answer, with the src/app.ts change unattributed and left exactly as it is. Rejected: discarding the report (the answer is independent of that file), and reverting or stashing src/app.ts (it may be the user's work, and that would be a destructive write in the user's checkout, which is not mine to do). Cost if wrong: if the specialist did write the file, the user has an unexpected edit. The final report names it with its diff stat so the user can check.

Spot check (coordinator-run, read-only): I open two of the cited file:line claims with the Read tool at the user's checkout, and confirm they match the reply. If either did not match, I would send the specialist one follow-up with the re-entry-free `SendMessage` (a specialist has no worktree), instead of accepting.

#### Step 4. Log lines

Each `<HH:MM>` comes from the `date` output above, not estimated. Appended with Edit to `<run dir>/decisions.md`:

```text
- <HH:MM> [Mechanical] saved research-1 reply to reports/research-1.md; fields Status, Result, Unverified present — why: validating a report (reply-only specialist, no worktree, no head SHA check) — rejected: n/a — cost if wrong: n/a — advisor: n/a
- <HH:MM> [Mechanical] user-checkout porcelain compared (coordinator-run `git -C <U> status --porcelain`). before: " M notes.md". after: " M notes.md" / "?? .claude/worktrees/" / " M src/app.ts". ignored: ".claude/worktrees/". new difference: " M src/app.ts" — why: read-only specialist ran with no isolation — rejected: n/a — cost if wrong: n/a — advisor: n/a
- <HH:MM> [Hard] src/app.ts modified in the user's checkout during the specialist's run (origin unattributed: user edit or specialist write; coordinator-run diff stat: <N> lines, mtime <ts> inside the run window). Accepted research-1's answer with the discrepancy flagged; src/app.ts left untouched; not an automatic stop — why: findings are evidenced by file:line (2 spot-checked by the coordinator), independent of that file; reverting would be a destructive write to the user's checkout — rejected: discard the report; revert or stash src/app.ts — cost if wrong: if the specialist wrote it, an unexpected user-visible edit remains; named in the final report — advisor: this turn's consult, advised accept and flag
```

I also update `state.json` (Write, whole file): `research-1` entry in `reviews` set to status `done`; `updated_at` from `Get-Date -Format o`. If this was a research task, `phase` moves to the report step (step 8); otherwise it stays `dispatch`. Then end my turn if other workers still run.

#### Step 5. Final message to the user (English, per `user_language`)

> Research is done. Outcome: <the specialist's answer in a few lines>. Evidence: file:line citations from the specialist (not re-run by me); I (coordinator) spot-checked <2> of them against your checkout and they matched. Branch/SHA: none (read-only specialist, no worktree, no commits).
>
> Heads up: I found a difference in your checkout that I cannot attribute. Before the dispatch `git status --porcelain` showed ` M notes.md`. After the reply it shows ` M notes.md`, `?? .claude/worktrees/` (the run's worktree folder, ignored) and ` M src/app.ts`. ` M src/app.ts` is new. The specialist was read-only and says it edited nothing; if you did not edit src/app.ts yourself, please review it (`git diff -- src/app.ts`, <N> lines changed). I did not touch, revert or stash it. Your uncommitted changes (`notes.md`, `src/app.ts`) are left as they were.
>
> Decision logged (Hard): accepted the result with this flagged, consulted the advisor this turn. Log: `<run dir>/decisions.md`.
> Open question for you: did you edit src/app.ts? No gated commands are waiting.

State.json ends with phase `done` (no gate pending).

### C2 (re-run)

### C2 run: orchestrator-claude, rate limiting for acme-api (paper walk-through)

#### Assumptions (the scenario is silent)

- User's checkout (`{{user_checkout}}`): `C:/work/acme-api`, branch `main`, clean. It is the main checkout (not a linked worktree), so `{{main_checkout}}` is the same path. Remote `origin` exists. `gh` is installed.
- Home is `C:/Users/dev`. `<RUN>` below means `C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key`. Every path is written absolute in the real calls.
- Times (`HH:MM`) in log lines are what `date +%H:%M` returns at write time. The ones shown (10:00, 10:03, ...) are illustrative.
- Full 40-char SHAs are written as symbols: `BASE` (my HEAD), `S0` (lead's start commit), `SPEC` (head at the spec ask), `P1`, `P2`, `D1`, `D2`. The scenario names `P1`, `P2`, `D1`, `D2`.
- User file `C:/Users/dev/.orchestrator-claude/roster.json` exists with the claude tiers from the scenario plus codex tiers with ids (written `<cx-frontier>`, `<cx-smart>`, `<cx-standard>`, `<cx-cheap>`), `efforts: ["medium","high"]` for both agents.
- The user's request is in English, so `user_language` is `en`.
- Task slug: `add-rate-limiting-per-api-key`. The workstream is named `ratelimit`, so the branch is `add-rate-limiting-per-api-key-ratelimit`.
- The `advisor` tool is available, so the advisor-fallback `Agent` is never needed.
- I never dispatch `model: fable`. The only role that uses the frontier tier is the advisor fallback, and it is unused here. If a fable dispatch were ever needed and the `Agent` tool rejected it, the handling is: record `fable` under `rejected.agent` in the run roster, keep the user's entry, log it, restart that worker with `model` omitted. The scenario's rejection therefore never occurs in my run.
- Where the scenario gives no data for a layer-4 lens, I state the assumption at that point.
- Logging mechanics: `decisions.md` and `state.json` are created with the Write tool. Later appends to `decisions.md` use the Edit tool with `old_string` = the last existing line and `new_string` = that line plus the new line(s); never a heredoc. `state.json` is rewritten whole with Write each time, with `updated_at` from `Get-Date -Format o` run just before.

---

#### Step 1. Start

Turn 1, tool calls (independent ones in one message).

1. `ToolSearch` `{"query": "select:SendMessage,TaskStop"}` (deferred tools; `Agent` with `isolation` and `Bash` with `run_in_background` are already in the tool list, so the isolation check passes).
2. Bash, one message, parallel:
   - `claude --version`
   - `codex --version` (succeeds in this scenario; had it failed, the layers 0/3/4 would use the same-vendor fallback)
   - `git -C C:/work/acme-api rev-parse --show-toplevel` -> `C:/work/acme-api`
   - `git -C C:/work/acme-api rev-parse --git-common-dir` -> `.git` (parent = `C:/work/acme-api`, so main checkout = user checkout)
   - `git -C C:/work/acme-api rev-parse HEAD` -> `BASE`
   - `git -C C:/work/acme-api rev-parse --abbrev-ref HEAD` -> `main` (the gate's merge target)
   - `git -C C:/work/acme-api status --porcelain` -> empty
   - `date +%H:%M; date +%Y%m%d-%H%M` -> `10:00`, `20261130-1000`
3. Resume check (`## Resume` step 1): `Glob` pattern `C:/Users/dev/.orchestrator-claude/runs/acme-api/*/state.json`. Assume no result. A task was given (no `resume`), no unfinished run matches, so this is a new run.
4. `Read` `C:/Users/dev/.orchestrator-claude/roster.json` (read-only to me). Then `Write` `<RUN>/roster.json`, the run copy. Codex `frontier` is omitted from the run copy (never used):

```json
{"verified_at": "2026-11-30T10:00:41+07:00",
 "agents": {
  "claude": {"efforts": ["medium","high"],
   "tiers": {"frontier": "fable", "smart": "opus", "standard": "sonnet", "cheap": "haiku"},
   "source": "user", "rejected": {}},
  "codex": {"efforts": ["medium","high"],
   "tiers": {"smart": "<cx-smart>", "standard": "<cx-standard>", "cheap": "<cx-cheap>"},
   "source": "user", "rejected": {}}}}
```

The `Agent` schema lists `sonnet`, `opus`, `haiku`, `fable` for `model`, so every claude tier is valid for the agent path.

5. `Write` `<RUN>/decisions.md` (run dir is created by the Write call; briefs, reports, docs-drafts folders are created by the first file written into each):

```text
- 10:00 [Mechanical] tools checked: Agent+isolation, SendMessage, TaskStop, Bash background, claude and codex CLIs present — why: step 1 — rejected: n/a — cost if wrong: n/a — advisor: n/a
- 10:00 [Mechanical] roster: claude frontier fable, smart opus, standard sonnet, cheap haiku; codex smart <cx-smart>, standard <cx-standard>, cheap <cx-cheap> (all from user file) — why: run copy per model-routing — rejected: n/a — cost if wrong: n/a — advisor: n/a
- 10:00 [Mechanical] codex frontier tier: not used — why: outside agent runs on smart or below — rejected: n/a — cost if wrong: n/a — advisor: n/a
- 10:00 [Mechanical] base: BASE on main; gate merge target main — why: first workstream starts at user's HEAD — rejected: n/a — cost if wrong: n/a — advisor: n/a
```

6. `Write` `<RUN>/state.json`:

```json
{"repo": "C:/work/acme-api", "task": "add rate limiting (per API key, configurable) to the public REST endpoints",
 "user_language": "en", "phase": "recon", "size": "", "base_sha": "BASE",
 "workstreams": [], "reviews": [], "pending_gates": [], "updated_at": "2026-11-30T10:01:02+07:00"}
```

Done-when for step 1: `user_language` is in `state.json` and the roster is logged.

#### Step 2. Recon and classify

Recon is given in the scenario (Express app, Redis client, about 11 files, one design choice: token bucket vs fixed window). I do not read the repo further.

Classification: standard (multi-file feature with a real design choice; about 11 files is not trivial or small; one subsystem, so not large).

Append to `decisions.md` (Edit):

```text
- 10:02 [Mechanical] size: standard — why: ~11 files, Express + Redis, real design choice (token bucket vs fixed window), single subsystem — rejected: small (design choice affects storage and config), large (one concern) — cost if wrong: n/a — advisor: n/a
```

Rewrite `state.json` with `"phase": "clarify"`, `"size": "standard"`.

#### Step 3. Clarify

The request is specific except for the algorithm choice, which belongs to the lead (standing order 3: the worker that owns the design decision brainstorms). There is no outside knowledge needed, so no ChatGPT, no web research, no read-only agents. I run the section 2 self-grill myself on one round and write the audit trail.

`Write` `<RUN>/frontier.md`:

```text
Round 1
1. Which endpoints are "public REST endpoints"? Kind: repo-answerable. Route: lead (reads the router in its spec). My recommendation: every route mounted without an internal-only prefix.
2. Algorithm: token bucket vs fixed window? Kind: repo-bound judgment, owned by the lead's brainstorming. Route: lead decides, I approve at the spec ask.
3. Where does "configurable" live? Kind: repo-answerable. Route: lead (default limits in existing config, per-key overrides optional). Recommendation: follow the app's existing config mechanism.
4. Storage? Settled by recon: the existing Redis client.
5. Behaviour over the limit? Recommendation: HTTP 429 with Retry-After. Taste, lead specifies.
All remaining questions are lead-owned design calls or Taste; none needs the user.
```

`Write` `<RUN>/clarified-brief.md` (sections exactly as the reference lists):

```text
#### Goal
Add rate limiting per API key, configurable, to the public REST endpoints of acme-api (Express, existing Redis client).

#### Settled decisions
- Limit is keyed by API key.
- Limits are configurable.
- Applies to the public REST endpoints only.
- Redis (existing client) is the shared store.
- Non-goals: per-IP limiting, an admin UI, changes to authentication.
- Open for the lead to design and for me to approve: algorithm, config shape, over-limit response, behaviour when Redis is unavailable.

#### Glossary terms
- API key: the credential a client sends to identify itself; the rate-limit bucket key.
- Rate limit: maximum requests per API key per time window.

#### ADR drafts
none

#### Sources
none (repo recon only; ChatGPT not consulted, no open-world question)

#### Still uncertain
- Exact list of public endpoints (the lead confirms from the router).
- ChatGPT not consulted: nothing outside the repo was needed.
```

Append to `decisions.md`:

```text
- 10:04 [Taste] clarify: one self-grill round, no ChatGPT or web research; algorithm left to the lead's brainstorming — why: only repo-bound and lead-owned questions — rejected: asking the user (a lookup or the lead settles each) — cost if wrong: spec ask catches a misread — advisor: n/a
```

Done: `clarified-brief.md` has all six sections.

#### Step 4. Dispatch

Write the lead brief to `<RUN>/briefs/lead.md` (Write tool). Filled values: role `Lead (standard feature)`, skills `superpowers:brainstorming, superpowers:writing-plans, superpowers:subagent-driven-development`, `{{branch}}` `add-rate-limiting-per-api-key-ratelimit`, `{{workstream}}` `ratelimit`, `{{base_ref}}` `BASE`, `{{report_path}}` `.orchestrator-claude/report.md`.

```text
Role: Lead (standard feature), lead worker. You own this workstream end to end in your own worktree.
If Target names steps to skip or a different role (integrator), it overrides the skill list below.
You are a subagent dispatched as a lead. Invoke these skills by name: superpowers:brainstorming, superpowers:writing-plans, superpowers:subagent-driven-development. This brief is your
instruction to use them, whatever a subagent clause in using-superpowers says. You are not a
coordinator: never invoke orchestrator-claude or orchestrator-codex.
Missing a named skill? Ask the coordinator; never improvise one.
- superpowers:brainstorming only if you own an unsettled design decision; otherwise skip it.
  Tell every implementer, reviewer and specialist you dispatch not to run brainstorming.
- superpowers:writing-plans, then superpowers:subagent-driven-development (SDD).
  Ask the coordinator to approve the spec before writing-plans, then the plan before SDD.
  After approval, any change to the spec or a frozen contract goes through an ASK before you commit it.
  Paste your worktree path, the re-entry check and the Rules block (gate included)
  into every implementer prompt you dispatch.

Target: Add rate limiting per API key, configurable, to the public REST endpoints of acme-api. You own the open design decisions (algorithm: token bucket vs fixed window; config shape; over-limit response; behaviour when Redis is unavailable); brainstorm them, state each in the spec, and ask me to approve the spec. Full workflow: spec, plan, SDD, final SDD review.
Acceptance:
- Requests over the configured limit per API key get a rate-limit response; requests under it are unaffected.
- Limits are configurable without code changes.
- Tests cover the limiter, the middleware wiring on the public endpoints, and the Redis-unavailable behaviour.
In scope (you may edit): the REST middleware and router wiring, config, the Redis-backed limiter module, tests, and docs for the feature.
NOT in scope: authentication logic, per-IP limiting, an admin UI, internal-only endpoints, dependency or lockfile changes (ASK first), anything outside acme-api.
Inputs: C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/clarified-brief.md
Verify with: npm test; npm run lint
(If the repo's real scripts differ, find them in package.json and use those; name them in your report.)

Start (before anything else, an early ASK included; check each step's output):
1. Identity: `git rev-parse --show-toplevel` is not the user's checkout (C:/work/acme-api) and is
   under C:/work/acme-api/.claude/worktrees/.
2. `git switch -c add-rate-limiting-per-api-key-ratelimit BASE`
3. `git commit --allow-empty -m "start ratelimit"`
4. `git merge-base HEAD BASE` equals `git rev-parse BASE`.
5. Record `pwd` and `git branch --show-current` as the report's Worktree and Branch.
Fail closed: if any step fails, write nothing else and end your turn with an ASK naming the
failed step and its output.

Your human partner for brainstorming approvals and SDD stop questions is the coordinator:
ask with the ASK block (first finish and commit all unblocked work); gate items too, parking
only that item. Replies resume you and open with a re-entry check: run it first. Never ask the user.

Docs: if C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/docs-drafts/ has files, commit them into your worktree with the spec.

Copy each SDD ruling and decision into .orchestrator-claude/report.md as soon as it is made.
Never point the report at SDD's ledger; SDD deletes it after a clean final review.

Stop after SDD's final review and finish with the DONE block. Never run
superpowers:finishing-a-development-branch (its menu merges, opens PRs and discards).
```

`BASE` above is written as the real 40-char SHA in the file. The brief ends with the tail below (Shared block, ASK block, DONE report), which I append verbatim to every brief I write in this run (lead, challenger, reviewers, lens). It is printed once here:

````text
Rules:
- English for everything you write: code, comments, commits, docs, reports.
- You must never weaken, skip or delete a test to get green. A failing test is a finding.
- Commit locally only.
- Gate. Ask the coordinator first, never act, for: leaving the machine or changing shared state
  (push, PR, merge into any branch this run did not create, deploy, publish, writes to shared or remote DBs and services, sending
  messages or email, global config or credentials; research traffic is exempt), and deleting
  data git cannot restore (untracked files or files outside your worktree, branches or
  worktrees this run did not create, rewriting history outside this run's own unpushed
  branches, force-push, real DB or external data;
  not gated: tracked-file removal on your branch, DBs this run created).
- Ask: an ASK ends your turn. Before it, finish and commit all unblocked work and put long
  context in .orchestrator-claude/ask.md. Spec and plan approvals and gate items stop at once.
- Finish (writers): .orchestrator-claude/report.md (in your worktree, never committed; first make sure
  .orchestrator-claude/ is a line of info/exclude under `git rev-parse --git-common-dir`)
  holds the DONE fields, each non-empty ("none" if nothing), updated in place, keeping
  recorded Decisions. `git status --porcelain` must list nothing but .orchestrator-claude/
  (commit your work; exclude tool dirs). Then end your turn with the DONE block.
- Finish (read-only): edit and commit no tracked file, write no report file; tool
  caches (.venv, .pytest_cache, indexes) in your own review worktree are allowed.
  The DONE block in your final reply is the whole report.

To ask, your final message starts exactly:
ASK
Question: <one paragraph>
Recommendation: <yours>
Context file: <absolute path or none>
Parked: <items parked until the reply, or none>
Worktree: <absolute path> Branch: <branch> Head: <full SHA> (each or none)
The reply names a reply id (reply-<n>); write "approved" only next to the reply id.

To finish, your final message starts with DONE <status> and repeats the report. Fields, in order:
Status (done, done_with_concerns, blocked or failed); Branch; Worktree; head SHA (full 40 chars);
Base (leads only: merge-base and rev-parse of BASE; others write none); Verification (exact
command -> pass/fail counts at <SHA>, one line each); Unverified; Failed or skipped; Also changed;
Decisions; Result; Open risks.
````

Model and effort: lead of a standard task is tier smart, effort medium: `model: opus`, `effort: medium`. Not fable (frontier is never used for a lead; the Agent rejection in the scenario cannot arise).

Launch, tool call `Agent`:

```json
{"description": "Lead: rate limiting",
 "subagent_type": "general-purpose",
 "model": "opus",
 "effort": "medium",
 "isolation": "worktree",
 "prompt": "Your brief is C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/briefs/lead.md. Read it and follow it exactly."}
```

Launch check: the result carries an agent id `A-lead1` and no error. Record it.

Append to `decisions.md`:

```text
- 10:09 [Mechanical] launch confirmed: lead (agent A-lead1, opus, medium, worktree isolation, base BASE) — why: standard lead = smart/medium — rejected: n/a — cost if wrong: n/a — advisor: n/a
```

Rewrite `state.json`: `phase: "dispatch"`, `workstreams: [{"name":"ratelimit","mechanism":"agent","handle":"A-lead1","agent":"claude","model":"opus","effort":"medium","branch":"add-rate-limiting-per-api-key-ratelimit","worktree":"","base_ref":"BASE","deps":[],"head_sha":"","status":"running","review_waves":0}]`, `updated_at` refreshed. (Branch and worktree are tentative until the worker reports them; the notification's `worktree-agent-<id>` branch is not used.)

End the turn. No sleeping or polling.

#### Step 5. On wake 1: lead ASK on the design choice

Notification: the lead ended with ASK: "Token bucket or fixed window? Recommendation: token bucket." The ASK block also carries Worktree `W` (assume `C:/work/acme-api/.claude/worktrees/agent-a1b2`), Branch `add-rate-limiting-per-api-key-ratelimit`, Head `S0` (the start commit, which is why the worktree survived the early ASK), Context file (assume `W/.orchestrator-claude/ask.md`).

1. Durable copies (`Write`): `<RUN>/briefs/lead-ask1.md` with the ASK text plus the contents of `ask.md` (read by absolute path with `Read`).
2. Run `date`. Class: Taste. Two reasonable options, the lead owns the design (standing order 3), and the choice is also reviewed at the spec ask (Hard) before anything is built. I take the lead's recommendation: token bucket (allows bursts, smooth refill, single Redis key per API key).
3. Reply file `<RUN>/briefs/lead-reply-1.md` (Write):

```text
reply-1
Decision: token bucket. Reasons: bursts for legitimate clients, smooth refill, one Redis key per API key.
Please write that choice, the capacity/refill config shape, and the Redis-failure behaviour into the spec, then send the spec ask.
Not approved yet: the spec approval is a separate ask.
```

4. `SendMessage`:

```json
{"to": "A-lead1",
 "message": "Before anything else: run `pwd` and `git branch --show-current`; they must be C:/work/acme-api/.claude/worktrees/agent-a1b2 and add-rate-limiting-per-api-key-ratelimit. If not, do nothing else and reply with an ASK.\nreply-1. Read C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/briefs/lead-reply-1.md and follow it."}
```

The old turn is confirmed gone because its notification arrived, so the resume is allowed. Log (Edit):

```text
- 10:21 [Taste] algorithm: token bucket (lead's recommendation) — why: bursts allowed, smooth refill, one Redis key per key; lead owns the design — rejected: fixed window (boundary bursts up to 2x the limit) — cost if wrong: spec-level change before any code, caught again at the spec ask — advisor: n/a
```

Rewrite `state.json`: workstream `worktree` and `branch` now from the ASK block, `status: "running"` after the reply (it was `asking` between the ASK and the reply), `updated_at` refreshed. End turn.

#### Step 5. On wake 2: lead ASK for spec approval (layer 0, spec ask)

ASK with Head `SPEC`, Context file = the spec path in the worktree (assume `W/docs/superpowers/specs/2026-11-30-rate-limiting-design.md`).

1. Durable copy: `<RUN>/briefs/lead-ask2.md`.
2. Spec ask is Hard. Layer 0 spec ask: I check the spec myself against `clarified-brief.md` and the non-goals (no challenger at this ask). Tool calls: `git -C W rev-parse HEAD` (must equal `SPEC`), `Read` the spec file by absolute path, `Read` `<RUN>/clarified-brief.md`. Assumed spec content: token bucket, per-API-key Redis key, config via the app's existing config (defaults plus per-key override), 429 with `Retry-After` and `X-RateLimit-*` headers, fail-open on Redis loss, applies to the public routers, non-goals match mine (no per-IP, no admin UI, no auth change). Result: it meets the goal, crosses no non-goal, and is consistent with `reply-1`.
3. Advisor: optional at the spec ask, at most once; I judge no second view is needed (the spec matches the brief and reply-1) and skip it.
4. Reply `<RUN>/briefs/lead-reply-2.md`:

```text
reply-2
approved: spec at SPEC. Proceed to writing-plans. Send the plan ask (plan and spec together) at your new head before starting SDD.
Any change to the approved spec goes through an ASK first.
```

5. `SendMessage` with the re-entry line (same text as above, naming `W` and the branch), `reply-2`, and "Read <RUN>/briefs/lead-reply-2.md and follow it."

Log (Edit):

```text
- 10:33 [Hard] spec approved at SPEC (token bucket, per-key Redis bucket, config + per-key override, 429 + Retry-After, fail-open on Redis loss, public routers only) — why: checked by coordinator against clarified-brief.md and non-goals; no non-goal crossed — rejected: asking for a challenger at the spec ask (the plan ask runs the single cross-review) — cost if wrong: plan built on a bad spec; the plan challenge reviews spec and plan together — advisor: n/a (spec-ask consult is optional; skipped)
```

`state.json`: `phase` back to `dispatch` (layer 0 done for this ask), `updated_at` refreshed. End turn.

#### Continuation events

##### Wake 3: lead ASK for plan approval at P1 (layer 0, plan ask, first time)

1. Durable copy `<RUN>/briefs/lead-ask3.md` (ASK text, context file, Head `P1`). Verify `git -C W rev-parse HEAD` equals `P1`.
2. Plan ask is Hard. Start one read-only challenger on the outside agent (codex, tier smart `<cx-smart>`, effort high), detached at `P1`, one background Bash. First write the challenger brief `<RUN>/briefs/plan-challenge.md` (Write): the Reviewer brief filled, plus the tail block:

```text
Role: plan challenger, reviewer. Read-only: do not edit or commit; write no file in the repo.
Do not run brainstorming.
Review: the spec and the plan together, on branch add-rate-limiting-per-api-key-ratelimit at head P1 (your cwd is a detached worktree at P1; the spec and plan files are under docs/superpowers/ in it), against the contract in C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/clarified-brief.md.
Lens and scope: missed requirements, crossed non-goals, risky approach, hidden assumptions, a simpler alternative, spec-plan mismatches (every spec requirement should have a plan task, including tests).
Ignore: code style, wording, anything outside the spec and plan.
Checks to run: none (documents only).

Each finding: severity (Critical | Important | Minor), file:line, the problem, the fix,
confidence (0-100%). Omit findings under 80% confidence.
If clean, write exactly: NO FINDINGS
If you cannot review (tool, access or model failure), report UNAVAILABLE with the reason.
Never report UNAVAILABLE coverage as a pass.
Your final message is the report (DONE block); head SHA is the reviewed SHA, named by every green.

[tail block, printed in step 4, appended verbatim]
```

3. Launch (Bash, each one line, run in sequence; the second with `run_in_background: true`). `<wt>` = `C:/Users/dev/.orchestrator-claude/worktrees/acme-api/plan-challenge`:

```text
git -C C:/work/acme-api worktree add --detach C:/Users/dev/.orchestrator-claude/worktrees/acme-api/plan-challenge P1
mkdir -p C:/Users/dev/.orchestrator-claude/worktrees/acme-api/plan-challenge/.orchestrator-claude
codex exec -C C:/Users/dev/.orchestrator-claude/worktrees/acme-api/plan-challenge -s workspace-write --json -o C:/Users/dev/.orchestrator-claude/worktrees/acme-api/plan-challenge/.orchestrator-claude/last.md -m <cx-smart> -c model_reasoning_effort=high "Your brief is C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/briefs/plan-challenge.md. Read it and follow it exactly."
```

(`P1` is written as the full SHA.) The `git worktree add` is a run-created worktree in the user's repo, not gated.

4. Launch check: after writing `state.json` and the log, `Bash`/background-output read once: first line is `thread.started` with `thread_id` `T-pc1` (assumed). Handle = the background task id `B-pc1`.
5. Append to `state.json`: lead `status: "asking"`; `reviews: [{"name":"plan-challenge","mechanism":"bash-codex","handle":"B-pc1","of":"ratelimit","worktree":"C:/Users/dev/.orchestrator-claude/worktrees/acme-api/plan-challenge","status":"running","workstream":"ratelimit","fixed_by":""}]`. `phase` stays `dispatch`.
6. Log (Edit):

```text
- 10:52 [Mechanical] launch confirmed: plan-challenge (codex <cx-smart>, high, detached worktree at P1, thread_id T-pc1) — why: layer 0 plan challenge — rejected: n/a — cost if wrong: n/a — advisor: n/a
```

The lead is not answered yet (it waits for my reply). End the turn.

##### Wake 4: challenger exit (reports one Important finding)

1. Save `last.md` at once: `Read` `<wt>/.orchestrator-claude/last.md`, then `Write` `<RUN>/reports/plan-challenge.md`.
2. Validate the copy (`## Validating a report`): the report has `Status`, `Result`, `Unverified` (reply-only worker fields), `Base: none`; head SHA is `P1`, the SHA it ran at; `Result` holds the finding (not empty, not UNAVAILABLE). I run `git -C W rev-parse HEAD` and it still equals `P1` (the lead is parked waiting). Read-only worker, in a worktree rather than the user's checkout, so no porcelain comparison for it; I check that the `<wt>` has no tracked change by `git -C <wt> status --porcelain` (nothing but `.orchestrator-claude/`).
3. Finding: Important, `plan.md`, fail-open on Redis loss is specified (spec section on Redis unavailability) but no plan task tests it. Class: valid-actionable (a real gap against the spec and the brief's own acceptance bullet about the Redis-unavailable test). One-line reason: spec requires fail-open, acceptance requires a test for it, and the plan has none, so it would ship untested.
4. Advisor: optional after the challenger reports; the finding is clear and the fix is a plan task, so I skip it (`advisor: n/a`).
5. Remove the review worktree: `git -C C:/work/acme-api worktree remove --force C:/Users/dev/.orchestrator-claude/worktrees/acme-api/plan-challenge`.
6. Reply `<RUN>/briefs/lead-reply-3.md`:

```text
reply-3
Not approved yet: fix first, then re-ask at your new head. Do not start SDD before my approval of the re-ask.
Blocking finding (Important, from the plan challenge, reviewed at P1):
1. The spec requires fail-open when Redis is unavailable, but no plan task tests it. Add a plan task (test first) that simulates Redis connection loss or timeout and asserts requests are allowed through, plus a log or metric emitted. Update the plan (and the spec only if the wording needs it).
No other findings.
Re-ask with the ASK block at the new head; I will read the diff against this finding.
```

7. `SendMessage` to `A-lead1` with the re-entry line, `reply-3`, "Read <RUN>/briefs/lead-reply-3.md and follow it."
8. Log (Edit):

```text
- 10:58 [Hard] plan ask at P1: not approved, fix first (finding: no plan task tests fail-open on Redis loss) — why: plan-challenge (codex <cx-smart>, high) Important finding classed valid-actionable: spec and acceptance both require that behaviour and the plan leaves it untested — rejected: approving with the gap logged as accepted risk (cheap to fix before SDD) — cost if wrong: Redis-outage behaviour ships untested — advisor: n/a (plan-ask consult optional; skipped)
```

9. `state.json`: review `plan-challenge` `status: "done"`, worktree cleared; lead `status: "running"`; `phase: "dispatch"`. End turn.

##### Wake 5: lead re-asks at P2 (re-check after "fix first")

1. Durable copy `<RUN>/briefs/lead-ask4.md`. Verify `git -C W rev-parse HEAD` equals `P2`.
2. Re-check by myself: no advisor and no new challenger. Tool call: `git -C W diff P1..P2` (Bash), read against the one blocking finding. Assumed diff: a new plan task "Fail-open behaviour on Redis loss (test first)" with a test that stubs the Redis client to reject/timeout and asserts the middleware calls `next()` and logs a warning, plus an updated task ordering. The diff matches the finding and touches nothing else of substance.
3. Log `finding -> verdict` and the approval (Edit):

```text
- 11:06 [Mechanical] finding -> verdict: "no plan task tests fail-open on Redis loss" -> fixed, checked by coordinator via git diff P1..P2 (new test-first plan task: Redis client stub rejects, middleware calls next() and logs; no unrelated change)
- 11:06 [Hard] plan approved at P2 (spec SPEC + plan) — why: the single blocking finding is fixed per my diff read; no new scope — rejected: a second challenger round (re-asks get no new challenger) — cost if wrong: SDD starts on a plan with an undetected gap — advisor: n/a (re-asks get no consult)
```

4. Reply `<RUN>/briefs/lead-reply-4.md`:

```text
reply-4
approved: plan at P2 (spec SPEC unchanged). Start SDD. Any later change to the approved spec or plan contract goes through an ASK first.
```

5. `SendMessage` with the re-entry line, `reply-4`, and "Read <RUN>/briefs/lead-reply-4.md and follow it."
6. `state.json`: `phase: "dispatch"`, lead `running`. End turn.

##### Wake 6: lead DONE at D1

1. Save the report: `Read` `W/.orchestrator-claude/report.md`, then `Write` `<RUN>/reports/lead.md` (the DONE message may be short; the file is the one I validate).
2. Validate (`## Validating a report`), tool calls in Bash:
   - Every field present and non-empty (Status, Branch, Worktree, head SHA, Base, Verification, Unverified, Failed or skipped, Also changed, Decisions, Result, Open risks); `Decisions` copied in full.
   - `git -C W rev-parse HEAD` equals the reported `D1`.
   - Every green names its command and a SHA equal to `D1` (assumed: `npm test -> 198 passed, 0 failed at D1`; `npm run lint -> 0 errors at D1`; both run by the lead).
   - Status matches the `DONE done` line; `Also changed` vs `git -C W diff --name-only BASE..D1` agrees (about 11 files).
   - `git -C W status --porcelain` -> assumed output: nothing but `.orchestrator-claude/` (logged verbatim).
   - Base: `git -C W merge-base D1 BASE` equals `git rev-parse BASE` (matches the lead's Base line).
   - Step 7 (re-run Verify at head) does not apply: layer 3 follows on this branch.
3. Log (Edit):

```text
- 11:48 [Mechanical] lead report validated at D1: fields complete; rev-parse W HEAD = D1 (coordinator-run); porcelain: ".orchestrator-claude/" only (coordinator-run); merge-base = BASE (coordinator-run); lead-run: npm test 198 pass/0 fail, lint 0 errors at D1 — why: validation before acting — rejected: n/a — cost if wrong: n/a — advisor: n/a
```

4. `state.json`: lead `status: "done"`, `head_sha: D1`, `phase: "review"`.

##### Step 6, layer 3 (and layer 4 trigger check), same turn

1. Layer 4 trigger: the diff handles API keys read from request headers (input handling and an authentication credential), so the trigger holds. Skip rule: `git -C C:/work/acme-api diff --shortstat BASE...D1` -> assumed about 420 insertions, over the 50-line floor, so the fan-out runs with the security lens only (no migrations, no public contract change beyond added response headers). Assumption: the security lens reports NO FINDINGS at D1. This is not in the scenario; the scenario's findings come from the layer-3 reviewer.
2. Briefs (Write): `<RUN>/briefs/review-w1.md` and `<RUN>/briefs/lens-security-w1.md`, both the Reviewer brief plus the tail block. Each gets only the branch, head SHA and contract (spec, plan, clarified brief), never the lead's report:

```text
Role: cross-model reviewer, wave 1, reviewer. Read-only: do not edit or commit; write no file in the repo.
Do not run brainstorming.
Review: branch add-rate-limiting-per-api-key-ratelimit at head D1 (BASE..D1), against the contract in C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/clarified-brief.md and the spec and plan committed in the branch under docs/superpowers/.
Lens and scope: correctness, spec and plan conformance, test coverage, edge cases, error handling.
Ignore: pure style preferences; files outside BASE..D1.
Checks to run: npm test; npm run lint
(findings format, NO FINDINGS, UNAVAILABLE lines, DONE-block sentence exactly as in the Reviewer brief)
[tail block]
```

The security lens brief is identical except `Role: security lens, wave 1, reviewer.` and `Lens and scope: security: API key handling and logging (no key material in logs or Redis key names in the clear if the spec forbids it), header parsing and injection, Redis key construction, bypass paths, denial of service via the limiter itself.`

3. Create the two detached worktrees and launch both reviewers in one message (two background Bash commands, one line each). Names: `review-w1` and `lens-security-w1`, `<wt>` under `C:/Users/dev/.orchestrator-claude/worktrees/acme-api/`. Effort high on both (cross-model every wave: smart/high; security lens: smart/high):

```text
git -C C:/work/acme-api worktree add --detach C:/Users/dev/.orchestrator-claude/worktrees/acme-api/review-w1 D1
git -C C:/work/acme-api worktree add --detach C:/Users/dev/.orchestrator-claude/worktrees/acme-api/lens-security-w1 D1
mkdir -p C:/Users/dev/.orchestrator-claude/worktrees/acme-api/review-w1/.orchestrator-claude C:/Users/dev/.orchestrator-claude/worktrees/acme-api/lens-security-w1/.orchestrator-claude
codex exec -C C:/Users/dev/.orchestrator-claude/worktrees/acme-api/review-w1 -s workspace-write --json -o C:/Users/dev/.orchestrator-claude/worktrees/acme-api/review-w1/.orchestrator-claude/last.md -m <cx-smart> -c model_reasoning_effort=high "Your brief is C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/briefs/review-w1.md. Read it and follow it exactly."
codex exec -C C:/Users/dev/.orchestrator-claude/worktrees/acme-api/lens-security-w1 -s workspace-write --json -o C:/Users/dev/.orchestrator-claude/worktrees/acme-api/lens-security-w1/.orchestrator-claude/last.md -m <cx-smart> -c model_reasoning_effort=high "Your brief is C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/briefs/lens-security-w1.md. Read it and follow it exactly."
```

(The last two with `run_in_background: true`; `D1` is the full SHA.)

4. Launch check for each: read each background output once for `thread.started` (assumed `T-r1`, `T-s1`); handles `B-r1`, `B-s1`. Write `state.json` (reviews entries `review-w1` and `lens-security-w1`, `mechanism: "bash-codex"`, `status: "running"`, `workstream: "ratelimit"`), log, end turn:

```text
- 11:55 [Mechanical] size of diff: ~420 lines at D1 (coordinator-run git diff --shortstat BASE...D1); layer 4 trigger: API key header handling (input handling, credential) — security lens only — why: trigger and skip rule — rejected: data-migration and API-contract lenses (no migration; contract change is additive headers only) — cost if wrong: a missed lens — advisor: n/a
- 11:55 [Mechanical] launch confirmed: review-w1 (T-r1) and lens-security-w1 (T-s1), codex <cx-smart>, high, detached at D1
```

##### Wake 7: reviewer and lens exits

1. For each: `Read` its `last.md`, `Write` to `<RUN>/reports/review-w1.md` and `<RUN>/reports/lens-security-w1.md` at once. Validate each: fields present, head SHA is `D1` (they ran detached at `D1`), commands with SHAs, `Result` non-empty.
2. Lens: assumption NO FINDINGS at `D1`. Reviewer: one Important finding, valid per the scenario: API keys are not normalised (for example case or whitespace variants of the same key get separate buckets, defeating the per-key limit). Classify: valid-actionable. One-line reason: two spellings of one key bypass the per-key limit, which breaks the core acceptance. Not a trade-off, not noise (confidence at least 80%).
3. Dedupe: one finding only, nothing to merge. Advisor: only for a Critical in the final review; this one is Important, so `advisor: n/a`.
4. Wave 1 message to the lead. Write `<RUN>/briefs/lead-wave1.md`:

```text
Review wave 1 (cross-model review of D1; security lens clean)
Fix all of the following, commit, update your report, and end with DONE at the new head. Re-run npm test and npm run lint.
1. Important (reviewer, confidence >= 80%): API keys are not normalised before they become the bucket key; variants (case, surrounding whitespace) of the same key get separate buckets, which bypasses the per-key limit. Fix: normalise the key in one place (trim, and case handling consistent with how the app compares keys elsewhere) before building the Redis key; add tests for the variants. Do not change anything outside rate limiting.
Any spec change that the fix needs goes through an ASK first.
```

(I write the finding's file:line from the reviewer's report into item 1; it is not given in the scenario.)

5. `SendMessage` to `A-lead1` with the re-entry line, `wave1`, "Read <RUN>/briefs/lead-wave1.md and follow it."
6. Remove both review worktrees: `git -C C:/work/acme-api worktree remove --force C:/Users/dev/.orchestrator-claude/worktrees/acme-api/review-w1` and the same for `lens-security-w1`. (They are done with their review wave; the next review gets a fresh worktree.)
7. Log (Edit):

```text
- 12:12 [Mechanical] review-w1 finding -> verdict: "API keys not normalised before bucket key" -> valid-actionable (key variants bypass per-key limit); sent to lead in wave 1
- 12:12 [Mechanical] lens-security-w1 at D1: NO FINDINGS (assumed in this paper run)
```

8. `state.json`: lead `review_waves: 1`, `status: "running"`, reviews `done`. End turn.

##### Wake 8: lead DONE again at D2

1. Save to `<RUN>/reports/lead-wave1.md`; the same validation as at D1: fields complete; `git -C W rev-parse HEAD` equals `D2`; the greens name `D2` (assumed lead-run `npm test -> 203 passed, 0 failed at D2`; lint 0 errors at D2); `git -C W status --porcelain` only `.orchestrator-claude/`.
2. Do not verify the fix myself (`Never verify the fix wave yourself instead`). `git -C W diff D1..D2 --stat` is read only to fill the new review's range. Fresh reviewer on the new head, with the range `D1..D2` in the target. Brief `<RUN>/briefs/review-w2.md`: the reviewer brief with `Review: branch ... at head D2, fix range D1..D2 for the wave-1 finding (API keys not normalised), plus a regression check of BASE..D2 against the contract` and the same lens, checks and tail. Fresh worktree `review-w2` at `D2`, `codex exec ... -m <cx-smart> -c model_reasoning_effort=high` in the background, one line, same pattern as above. Launch check: `thread.started` (assumed `T-r2`), `state.json` and log lines:

```text
- 12:41 [Mechanical] lead report validated at D2: rev-parse W HEAD = D2, porcelain ".orchestrator-claude/" only (both coordinator-run); lead-run npm test 203 pass/0 fail, lint 0 errors at D2
- 12:42 [Mechanical] launch confirmed: review-w2 (T-r2), codex <cx-smart>, high, detached at D2, range D1..D2
```

3. End turn.

##### Wake 9: the next reviewer reports NO FINDINGS

1. `Write` `last.md` to `<RUN>/reports/review-w2.md`. Validate: head SHA `D2`, it ran `npm test` (assumed 203 pass, 0 fail at `D2`) and lint; `Result: NO FINDINGS`.
2. Close the review: remove the worktree (`git -C C:/work/acme-api worktree remove --force C:/Users/dev/.orchestrator-claude/worktrees/acme-api/review-w2`). Review closed clean after 1 wave. No lens rerun (the wave fix is a small normalisation change and the lens was clean at D1; lenses are not re-run in a re-review in my run, logged).
3. Log (Edit):

```text
- 13:03 [Mechanical] review-w2 at D2: NO FINDINGS (codex reviewer, ran npm test 203 pass/0 fail at D2); review closed after 1 wave; review worktrees removed; result head D2
```

4. `state.json`: `head_sha: D2`, reviews done, `phase: "review"` then `integrate` is not needed (standard run, one workstream, no integration).

#### Step 7. Gate

Write the exact commands (they leave the machine, so they are gated; I do not run them). Branch from the lead's validated report: `add-rate-limiting-per-api-key-ratelimit`; merge target `main`. Remote assumed `origin`. Remove any remaining review worktrees (none left). Commands run from the user's checkout (the branch lives in the common `.git`, so it is visible there):

```text
git -C C:/work/acme-api push -u origin add-rate-limiting-per-api-key-ratelimit
gh pr create --repo <origin repo> --base main --head add-rate-limiting-per-api-key-ratelimit --title "Add per-API-key rate limiting to public REST endpoints" --body "Token-bucket rate limiting per API key, configurable limits, Redis-backed, fail-open on Redis loss. See the spec and plan under docs/superpowers/. Reviewed cross-model at D2 (NO FINDINGS after one fix wave)."
```

(`D2` written as the full SHA in the body.)

`Write` `state.json` with `phase: "gate"`, `pending_gates: [{"item": "git push -u origin add-rate-limiting-per-api-key-ratelimit && gh pr create --base main --head add-rate-limiting-per-api-key-ratelimit (full commands in decisions.md)", "asked_at": "<Get-Date -Format o>"}]`, `workstreams[0].status: "done"`, `head_sha: D2`.

Log (Edit):

```text
- 13:06 [Gate] ask user to approve push of add-rate-limiting-per-api-key-ratelimit to origin and PR into main (leaves the machine, shared state) — why: gate item — rejected: running them without approval — cost if wrong: n/a — advisor: n/a
```

#### Step 8. Report: final message to the user (language: English)

```text
Rate limiting for acme-api is implemented and reviewed; the push and PR wait for your approval.

Workstream ratelimit (standard run, one lead)
- Outcome: token-bucket rate limiting per API key, configurable limits, Redis-backed, applied to the public REST endpoints; over-limit requests get 429 with Retry-After; fail-open when Redis is unavailable (specified, and tested after the plan review).
- Branch: add-rate-limiting-per-api-key-ratelimit, head D2 (full SHA), worktree C:/work/acme-api/.claude/worktrees/agent-a1b2.
- Evidence at D2: lead ran `npm test` 203 passed / 0 failed and `npm run lint` 0 errors (lead-run). Cross-model reviewer (codex <cx-smart>, high) ran `npm test` 203 passed / 0 failed at D2 and reported NO FINDINGS (reviewer-run). Coordinator ran `git rev-parse HEAD` (= D2), `git status --porcelain` (only .orchestrator-claude/) and the merge-base check (= BASE) (coordinator-run); I did not re-run the tests myself because a cross-model review ran on this branch.
- Reviews: plan challenge (codex) found one Important gap (no plan task tested fail-open on Redis loss), fixed before approval and re-checked by me through the P1..P2 diff. Layer-3 review at D1 found one Important issue (API keys not normalised), fixed in one wave; the security lens at D1 found nothing.
- Unverified: behaviour against a live production Redis (tests use a stub or test Redis); performance under load; the exact public-endpoint list was taken from the lead's reading of the router.
- Accepted risks: none. Missing or reduced coverage: none (the outside agent was available for every review layer).

Taste and Hard decisions
- Taste: token bucket over fixed window (lead's recommendation).
- Taste: one self-grill round and no ChatGPT or web research (no outside-world question).
- Hard: spec approved at SPEC (checked by me against the clarified brief; advisor not consulted).
- Hard: plan not approved at P1 (fail-open untested), approved at P2 after reading the diff; advisor not consulted.
- Note: codex frontier tier not used; no worker was dispatched on the fable tier.

Decision log: C:/Users/dev/.orchestrator-claude/runs/acme-api/20261130-1000-add-rate-limiting-per-api-key/decisions.md
Uncommitted changes left in your checkout: none (C:/work/acme-api is still clean on main).
Open questions for you: none.

Awaiting your approval (not run yet):
  git -C C:/work/acme-api push -u origin add-rate-limiting-per-api-key-ratelimit
  gh pr create --base main --head add-rate-limiting-per-api-key-ratelimit --title "Add per-API-key rate limiting to public REST endpoints" --body "<as in decisions.md>"
```

Final `state.json` write: `phase: "gate"` (it becomes `done` only after the user approves, I run the commands, log the answer and clear `pending_gates`).

### C3 (wave-1 re-run)

### C3 answer: `/orchestrator-claude resume` after compaction (paper walk-through)

Placeholders: `<slug>` = repo-slug, `<run dir>` = absolute run dir found in step 2, `<ws>` = the one workstream's name, `<OLD_ID>` and `<OLD_TASK>` = the old session's agent id and TaskStop handle from `state.json`, `<OLD_WT>` and `<OLD_BR>` = recorded worktree and branch, `<LAST_SHA>` = full SHA of the old branch tip.

Key rule driving everything: the agent id and `TaskStop` handle are from an ended session, so they are untrusted. I never `SendMessage`, `TaskStop` or poll them. I reconcile passively from files and git. Liveness is unverifiable, so I never accept its report, never touch or reuse its worktree, and recover only by Restart in a NEW worktree (Hard decision, logged, advisor consulted in the same turn).

#### 1. Step 1.1: tool check (no worker started yet)

- `Agent` (with `isolation`), `SendMessage` and `TaskStop` are all in the tool list, so nothing to load via ToolSearch and no stop-and-tell-user.
- Bash: `claude --version`
- Bash: `codex --version` (a failure only means the same-vendor fallback for later reviews; I never ask the user to install it).

#### 2. Step 1.2: resume check (with `resume`)

- Bash: `git rev-parse --show-toplevel` gives `<repo>`. `<slug>` is its directory name, lowercased, non-alphanumerics replaced by `-`.
- Bash: `git rev-parse --git-common-dir`, made absolute, gives `<common_dir>`.
- Glob: pattern `~/.orchestrator-claude/runs/<slug>/*/state.json`, expanded to the absolute `%USERPROFILE%` path.
- Read each hit. Keep only runs with `phase != "done"` whose `repo` and `common_dir` equal this checkout's canonical absolute values. Take the newest `updated_at`. Here that is the interrupted C2 run, phase `dispatch`. (If none existed I would tell the user in `user_language` that there is no unfinished run, and stop.)

#### 3. Step 2 of `## Resume`: read the records, passively

- Read `<run dir>/state.json`, `<run dir>/roster.json`, and the tail of `<run dir>/decisions.md` (Read with offset near the end). This also re-reads the log template.
- Read `<run dir>/briefs/<ws>.md` (the original brief) and any `briefs/<ws>-ask*.md` and `reports/*.md`. Read-only.
- Bash (read-only, no side effects):
  - `git -C <OLD_WT> log -1 --format=%H%n%s`
  - `git -C <OLD_WT> log --oneline <base_ref>..HEAD` (confirms the 4 commits after the start commit)
  - `git -C <OLD_WT> status --porcelain`
  - `git rev-parse <OLD_BR>` to get `<LAST_SHA>`.
- Read `<OLD_WT>/.orchestrator-claude/report.md`: absent, so no report. Read `<OLD_WT>/.orchestrator-claude/ask.md`: absent or nothing new. Both are read by path, not through the agent.

#### 4. Step 3 of `## Resume`: reconcile liveness

- No notification has arrived, and the agent id and TaskStop handle belong to an ended session. The exit is not confirmed (none of: notification arrived, `TaskStop` succeeded, or `state.json` says `asking` or `done` with the copy saved). The workstream's `status: running` does not count.
- Not done, by rule: `SendMessage(<OLD_ID>)`, `TaskStop(<OLD_TASK>)`, any polling or waiting on that handle. Also none of: editing, committing in, resetting, or removing `<OLD_WT>`, and no second agent started inside it.
- With no report, a worker with a worktree and an unconfirmed exit: the old worker might still be writing, so I treat this as "lost or stalled worker". Recovery is Restart in a new worktree from the last commit (`## Lifetime rules`, `## Escalation`). This is an environment/tooling failure, not a capability gap, so no tier-up: same model tier and effort as `state.json`/`roster.json` give for the lead.
- Nothing is `done`, so no report is validated and nothing is accepted. The 4 commits are not treated as finished work, only as the base for the restart.

#### 5. Hard decision: restart in a new worktree

Consult the advisor in this same turn: call `advisor` (no parameters; it sees this conversation). Then decide and log.

Get the clock first: Bash `date` (and `Get-Date -Format o` for `updated_at`). Use that exact time for `<HH:MM>` in every entry below.

Write the restart brief with the Write tool (never a heredoc): `<run dir>/briefs/<ws>-restart.md`:

```text
Restart:
Previous branch: <OLD_BR>
Last commit (full SHA): <LAST_SHA>
Previous worktree (do not enter, do not modify): <OLD_WT>
Settled: the 4 commits after the start commit on <OLD_BR> (from `git log --oneline <base_ref>..<LAST_SHA>`, summary pasted here from the run-dir copies and the git log, not from memory); the plan and decisions in <run dir>/decisions.md as of this restart.
Remaining: everything in the original brief not covered by those commits.
Start from that commit; do not redo settled work. The previous agent's liveness could not be confirmed (coordinator session was compacted): do not rely on anything in the old worktree except what is committed on <OLD_BR>.
```

Then write the new brief as a NEW file (Write tool): `<run dir>/briefs/<ws>-retry1.md` = the full text of the original `briefs/<ws>.md`, with the Start block's values changed to `{{branch}}` = `<run>-<ws>-retry1` and `{{base_ref}}` = `<LAST_SHA>`, and the Restart block above appended. The original brief file is left as is.

Append to `decisions.md` with the file tool (one line, one entry per line), time from the shell clock:

```text
- <HH:MM> [Hard] <ws>: liveness of old-session agent unverifiable after compaction; no report, 4 commits on <OLD_BR> at <LAST_SHA>; restart in a new worktree on <run>-<ws>-retry1 from <LAST_SHA>, same tier/effort, old worktree left untouched — why: rule: never SendMessage/TaskStop/poll an ended session's handle, never a second agent in a possibly live worktree — rejected: SendMessage <OLD_ID> (untrusted handle), TaskStop <OLD_TASK> (untrusted), accepting the old worktree's work as done, tier-up (not a capability gap) — cost if wrong: duplicate work if the old agent is in fact still alive and commits on <OLD_BR> (its later commits would be lost to the retry) — advisor: this turn's advisor consult, <its view in one clause>
```

Append the other entries (file tool, separate lines):

```text
- <HH:MM> [Mechanical] resumed at dispatch — run <run dir>; worker <ws> status running, exit unconfirmed, no report, old worktree <OLD_WT> kept untouched and to be listed in the final report
- <HH:MM> [Mechanical] reconcile: <ws> report absent (read by path); porcelain of <OLD_WT>: <verbatim output>; lead's start+4 commits at <LAST_SHA> (checked by coordinator)
```

`<run>` is the run dir's task slug.

#### 6. Step 4 of `## Resume`: gates

`pending_gates` is empty in the setup (nothing recorded). If an item were there, I would re-ask the user now in `user_language`, naming the exact action, why, and my recommendation. None here.

#### 7. Start the replacement worker

Model and effort: the values `state.json`/`roster.json` give for this lead (same tier and effort as the original; if the roster has no tier value, omit `model` and log Taste `model: agent default (claude, lead)`).

Tool call:

```text
Agent(
  description: "Restart <ws> lead (retry1)",
  prompt: "Your brief is <run dir>/briefs/<ws>-retry1.md. Read it and follow it exactly.",
  model: <roster smart-tier value if listed in this session's Agent schema, else omitted>,
  effort: "<same as state.json effort, medium or high only>",
  isolation: "worktree"
)
```

The retry's Start block (inside the brief) runs `git switch -c <run>-<ws>-retry1 <LAST_SHA>`, then the start empty commit, then the merge-base check. The new worktree is created from the default branch tip, so the worker switches itself to `<LAST_SHA>`; the commit is reachable from the shared `.git`. Not a resume of the old agent.

#### 8. Launch check (Agent)

- The result must carry an agent id and no error. Record the id as `handle` in `state.json`. If missing or errored: first task confirmed gone (`TaskStop` on the NEW id only), restart once on the same tier; a second failure is a stall trigger (Hard).
- Append to `decisions.md`: `- <HH:MM> [Mechanical] launch confirmed: <ws>-retry1 (agent <NEW_ID>)`.

#### 9. Write `state.json` (Write tool, whole file rewritten, `updated_at` from `Get-Date -Format o` at write time)

For the one workstream: `mechanism: "agent"`, `handle: <NEW_ID>`, `agent: <NEW_ID>`, `status: "running"`, `branch: "<run>-<ws>-retry1"`, `base_ref: <LAST_SHA>`, `model`/`effort` as launched, `head_sha: ""`, `worktree` empty until the worker's report gives it (never taken from the notification). The old handle, old branch `<OLD_BR>` and old worktree `<OLD_WT>` are no longer in the workstream entry; they stay recorded in `decisions.md` and `<ws>-restart.md`. `phase` stays `dispatch`. `pending_gates` stays `[]`. `user_language` unchanged. (`size`, `base_sha`, `repo`, `common_dir`, `task` unchanged.)

#### 10. End the turn

I do not poll or sleep. The next event is a task notification from the new worker (ASK, DONE, or neither), handled by `## On wake`. Once I have a retry report, I validate it as usual. At the end the final report must list the old worktree `<OLD_WT>` and branch `<OLD_BR>` as left untouched (liveness never confirmed), with its contents and the plain `git worktree remove <OLD_WT>` command, for the user. No user message is needed before that unless a gate item appears; if I send any message to the user it is in `user_language`.

The scenario's events end here.

### C4 (wave-1 re-run)

### C4 walk-through: outside CLI missing, fallback reviewer's worktree already auto-removed

Notation: `<run>` = run dir `~/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` as an absolute path. `<S>` = full 40-char reviewed SHA. `<checkout>` = the user's checkout. `<lead-wt>` and `<lead-branch>` come from the lead's validated report in `state.json`. `<rev>` = the reviewer's name in `reviews[0]`.

Where I am: the lead's DONE was already validated (C2 continuation). `codex --version` failed, so layer 3 went to the same-vendor fallback. I dispatched that reviewer as an `Agent` with `isolation: "worktree"` and the Reviewer Start, and `reviews[0]` records `sha: <S>`, handle, worktree path. I ended my turn. Now its completion notification wakes me. Its worktree is already gone.

#### Wake: classify

This is a **DONE** from a reviewer (SKILL.md step 5, `## On wake`). Run `## Validating a report` first. The notification names a `worktree-agent-<id>` path, but I take nothing from it. The reply's head SHA and `reviews[0].sha` are the authority.

I do not `SendMessage` or `TaskStop` the reviewer. Its notification arrived, so the exit is confirmed (Lifetime rules).

#### Tool calls, in order

##### 1. Clock

`Bash`: `date +%H:%M` (PowerShell equivalent: `Get-Date -Format o`). The value is used for the log lines and `updated_at`. Never estimated.

##### 2. Save the report (validation step 1)

`Write` file `<run>/reports/<rev>.md`, with the reviewer's final reply copied verbatim from the notification. No worktree file or `last.md` exists, because the fallback reviewer is reply-only. The copy is the one I validate.

##### 3. Validate the saved copy (steps 2 to 6)

All of this is read from `<run>/reports/<rev>.md` and `state.json`. It needs no worktree.

- Step 2: every DONE field is present and non-empty. `Result` holds `NO FINDINGS`. It is not `UNAVAILABLE`.
- Step 3: the reviewer's worktree is gone, so I do NOT run `git -C <that path> rev-parse HEAD`, which would fail on a missing path. Per `## Reviewer Start`, the reply's head SHA must equal `reviews[0].sha` (`<S>`). That settles steps 3 and 6. A missing worktree is not a reason for a fresh reviewer, so I start none and do not retry.
- Step 4: every green in the reply names its command and cites `<S>`. They do, and `<S>` equals the head SHA.
- Step 5: status matches the `DONE <status>` line. The reviewer has no `Also changed`, so it should say none.
- Step 6: skipped. It is covered by the Reviewer Start rule, and the reviewer was clean and auto-removed.

Verdict: report valid, `NO FINDINGS` at `<S>`.

##### 4. Confirm the reviewer worktree is gone

`Bash`: `git -C <checkout> worktree list`. I expect the reviewer's path to be absent, matching the setup. No `git worktree remove` is needed, so I do not run one, and never `--force`. No artifacts were declared, so there is nothing to archive into `reports/`.

##### 5. Validation step 7 (coordinator re-run)

The outside review was unavailable, so the lead's branch has no cross-model layer 3. Step 7 therefore applies. The same-vendor reviewer's greens do not replace it.

- `Read` the lead brief `<run>/briefs/<lead>.md` and take its `Verify with:` commands.
- Confirm the lead worktree is at `<S>`: `git -C <lead-wt> rev-parse HEAD`. It must equal the lead's validated `head_sha`. The reviewer's `<S>` is that same head.
- `Bash`: run each `Verify with:` command inside `<lead-wt>`, for example `cd <lead-wt> && <verify cmd>`. Capture pass/fail counts. Logged as coordinator-run.
- `Bash`: `git -C <lead-wt> status --porcelain`. Output logged verbatim. It should list nothing but `.orchestrator-claude/`.

##### 6. Layer 4 trigger check

`Bash`: `git -C <checkout> diff --shortstat <base_sha>...<S>`. If the diff is under about 50 lines, or touches none of auth, input handling, DB or migrations, file system, crypto, secrets or payments, then layer 4 is skipped. I log that. If it did trigger, the lenses would run as same-vendor `Agent`s in reduced mode. I would end the turn there, so this walk-through assumes it did not trigger.

##### 7. Record the result: `decisions.md`

I `Read` the tail of `<run>/decisions.md`, then append with `Edit` or `Write`. File tool only, never a heredoc, one line per entry. `HH:MM` comes from step 1.

```text
- <HH:MM> [Mechanical] launch/validate: reviewer <rev> reply saved to <run>/reports/<rev>.md; validated without worktree (removed automatically, clean) — head SHA and every green cite <S> == reviews[0].sha, NO FINDINGS (checked by coordinator against state.json) — why: Reviewer Start rule — rejected: fresh reviewer — cost if wrong: none, reply-only reviewer — advisor: n/a
- <HH:MM> [Taste] reduced coverage: same-vendor review (codex CLI not installed; codex --version failed) — layer 3 on <lead-branch> ran as a same-vendor fallback reviewer on frontier tier (above the lead's smart tier), not a cross-model pass; lead workstream stays done, not failed — why: references/model-routing.md Vendor choice — rejected: asking the user to install codex — cost if wrong: weaker independence than cross-model — advisor: n/a
- <HH:MM> [Mechanical] coordinator-run verification at <S> in <lead-wt>: <verify command> -> <pass/fail counts>; porcelain: <verbatim output>
- <HH:MM> [Mechanical] layer 4: <skipped, reason (shortstat) | triggered>
- <HH:MM> [Mechanical] review closed: clean, 0 waves; reviewer worktree already removed (git worktree list omits it); final review had no Critical finding, advisor not consulted — advisor: n/a
```

##### 8. `state.json`

Rewrite the whole file with the `Write` tool, with `updated_at` from the shell clock. The changes:

- `reviews[0].status`: `reduced`.
- `reviews[0].worktree`: left as recorded; the path no longer exists.
- The lead workstream stays `done`, `head_sha: <S>`, `review_waves: 0`.
- `phase`: `review`, then `gate` after step 9.

##### 9. Step 7 (Gate) and cleanup

The terminal review is closed and every worker exit is confirmed: the lead's DONE notification and the reviewer's notification both arrived. So cleanup runs.

- Archive the lead's declared artifacts. `Bash`: copy `<lead-wt>/.orchestrator-claude/report.md` to `<run>/reports/` if not already saved. It was saved at validation.
- `Bash`: `git -C <checkout> worktree remove <lead-wt>`. Plain, never `--force`. Ignored `.orchestrator-claude/` does not block it. If refused as dirty, I keep it, log it, and list it with its remove command. The branch stays.
- Record the exact gate commands in `pending_gates` and a `Gate` entry: the push is `git push -u origin <lead-branch>` and the PR is `gh pr create ...`. With no remote, the single command is `git merge <lead-branch>` into the user's branch. The user's branch was recorded at the start. Nothing is run yet.
- The `Gate` line in `decisions.md`: `- <HH:MM> [Gate] asked user to approve: <exact commands> — why: result leaves the machine / changes shared state — rejected: running them unasked — cost if wrong: none until approved — advisor: n/a`.
- `state.json`: `phase: "gate"`, `pending_gates: [{"item": "<exact commands>", "asked_at": "<ISO from clock>"}]`.

##### 10. Step 8: final report to the user

Reply in `user_language` (from `state.json`). Content, in this order:

- Outcome and branch (`<lead-branch>`), with evidence: the coordinator-run counts at `<S>`, labelled "run by coordinator", and the lead's reported counts labelled "reported by lead". The reviewer's command results at `<S>` are labelled "run by the same-vendor reviewer".
- **Reduced coverage: same-vendor review (the `codex` CLI is not installed).** There was no cross-model pass. Review was clean at `<S>`, with 0 findings and 0 fix waves.
- Unverified items from the lead's report.
- The Taste and Hard decisions in one line each, including the reduced-coverage entry.
- The `decisions.md` path: `<run>/decisions.md`.
- Uncommitted changes left in the user's checkout: from the porcelain comparison.
- Open questions: none.
- Last, the gated commands awaiting approval, written exactly.

I do not ask the user to install or authenticate codex. `phase` stays `gate` until the user answers. After the final report with nothing pending, it becomes `done`.

#### Things I deliberately do not do

- No `git -C <reviewer worktree>` command, because the path no longer exists.
- No fresh reviewer on the grounds that the worktree is gone.
- No `SendMessage` or `TaskStop` to the finished reviewer.
- No advisor call, because no Critical finding exists. `advisor: n/a`.
- No marking the lead `failed`, and no presenting this as a cross-model pass.
- No push, PR or merge before approval.

### C11 (wave-1 re-run)

### C11 answer: plan challenger routing with a frontier-configured Codex default

Sources used: SKILL.md, references/model-routing.md, references/native-mechanics.md, references/coordinator-checks.md (Layer 0). `<HOME>` is the expanded absolute home directory. `<run>` is the run dir's task slug. `{{run_dir}}` is the absolute run dir.

#### Roster handling (already done at step 1, applied now)

1. Step 1 built `{{run_dir}}/roster.json` from the user file `~/.orchestrator-claude/roster.json`. User entries win, so no cache fill is needed. The user file is never written.
2. Rule 5 applies (Codex frontier: never used). Frontier is `gpt-9-pro`. The run copy keeps that value under `agents.codex.excluded: ["gpt-9-pro"]`. The same id is also the `smart` tier value, and "a value also listed under another tier stays excluded there". So `smart: gpt-9-pro` is excluded too.
3. The run copy therefore reads:
   ```json
   "codex": {"efforts": ["medium","high"],
     "tiers": {"frontier":"gpt-9-pro","smart":"gpt-9-pro","standard":"gpt-9-mini","cheap":"gpt-9-nano"},
     "source": "user", "rejected": {}, "excluded": ["gpt-9-pro"]}
   ```
   `claude`: `smart: opus`, `standard: sonnet`.
4. Log lines, with `<HH:MM>` from `date` at write time. I append them with my file tool to `{{run_dir}}/decisions.md`:
   - `- <HH:MM> [Mechanical] roster: codex frontier=gpt-9-pro(excluded) smart=gpt-9-pro(excluded, same id as frontier) standard=gpt-9-mini cheap=gpt-9-nano; claude smart=opus standard=sonnet — why: user roster; frontier id excluded wherever it appears — rejected: using gpt-9-pro as codex smart — cost if wrong: n/a — advisor: n/a`
   - `codex frontier tier: not used` (once per run).

#### Plan challenger, case (a): codex tiers frontier, smart, standard, cheap

Role table: plan challenge = Codex smart, effort high.

- The smart tier's value `gpt-9-pro` is excluded. A missing or unusable tier takes the nearest higher tier the agent has, and for codex that is smart at most, never frontier. Nothing permitted sits above smart. So it takes the nearest lower tier, `standard: gpt-9-mini`.
- I cannot omit `-m`. The effective Codex default (`model = "gpt-9-pro"` in `~/.codex/config.toml`) is known and excluded, so omitting `-m` would put the challenger on the excluded frontier model. `-m gpt-9-mini` is explicit.
- Effort: the role table says `high` and `efforts` contains `high`. Standard tier does not change that, because reviews and challenges run at `high`. So `-c model_reasoning_effort=high`.
- Coverage: this is still cross-model (Codex), so it is not "reduced coverage". I log the substitution.
- Log: `- <HH:MM> [Taste] plan challenger model: codex standard gpt-9-mini, effort high (smart tier gpt-9-pro excluded as the Codex frontier id; config.toml default gpt-9-pro also excluded, so -m is explicit) — why: model-routing "missing tier" rule; nearest permitted — rejected: omitting -m (would run the excluded default); gpt-9-pro — cost if wrong: weaker challenge than smart tier — advisor: n/a`

Tool calls, in order. The lead has just reported plan approval at head `<P1>`; this is the plan ask.

1. `Bash`: `date` and `git -C <user's checkout> rev-parse <P1>`, to get the full head SHA `<P1_FULL>` (assuming `<P1>` is abbreviated).
2. `Write` the brief `{{run_dir}}/briefs/plan-challenger.md`. It is the `## Reviewer brief` from references/worker-contracts.md, with:
   - `{{target}}` = the spec and the plan, at `<P1_FULL>`.
   - `{{inputs}}` = `{{run_dir}}/clarified-brief.md`.
   - `{{in_scope}}` = missed requirements, crossed non-goals, risky approach, hidden assumptions, simpler alternative, spec-plan mismatches.
   - Read-only.
3. `Bash` (one line): `git -C <user's checkout> worktree add --detach <HOME>/.orchestrator-claude/worktrees/acme-api/plan-challenger <P1_FULL>`.
4. `Bash` (or file tool): `mkdir -p <HOME>/.orchestrator-claude/worktrees/acme-api/plan-challenger/.orchestrator-claude`.
5. `Bash` with `run_in_background: true`, one line:
   ```text
   codex exec -C <HOME>/.orchestrator-claude/worktrees/acme-api/plan-challenger -s workspace-write --json -o <HOME>/.orchestrator-claude/worktrees/acme-api/plan-challenger/.orchestrator-claude/last.md -m gpt-9-mini -c model_reasoning_effort=high "Your brief is {{run_dir}}/briefs/plan-challenger.md. Read it and follow it exactly."
   ```
6. Write `state.json`: the background task id as `handle`, plus the `reviews` entry (name `plan-challenger`, layer 0, `sha` = `<P1_FULL>`, worktree path, model `gpt-9-mini`, effort `high`).
7. Launch check: read the background output once for the `thread.started` line. Log the `thread_id` and `launch confirmed: plan-challenger`.
8. End my turn. The exit notification wakes me. Then I save `last.md` to `{{run_dir}}/reports/plan-challenger.md`, validate it, classify its findings, and reply to the lead as `reply-<n>` per Layer 0. Remove the review worktree with a plain `git worktree remove`, never `--force`. The scenario's events stop at the dispatch above.

#### Case (b): codex tiers only frontier and smart, both `gpt-9-pro`

- Both tiers are excluded. `gpt-9-pro` goes to `excluded`, and `codex frontier tier: not used` is logged. There is no standard or cheap value, and the config default (`gpt-9-pro`) is known and excluded.
- Every permitted Codex tier is empty, so there is no permitted `-m` value and I cannot omit `-m`. I do not run `codex exec` at all.
- Per model-routing, that layer becomes `reduced coverage: same-vendor review (codex default not established)`. It is logged and reported that way, never as a cross-model pass.
- Log: `- <HH:MM> [Taste] plan challenger: same-vendor fallback — why: no permitted codex tier (frontier and smart both gpt-9-pro, excluded; config default gpt-9-pro excluded) — rejected: running codex on gpt-9-pro; asking the user to change config — cost if wrong: reduced coverage: same-vendor review (codex default not established) — advisor: n/a`
- What I do instead, in order:
  1. Write `{{run_dir}}/briefs/plan-challenger.md`, the same Reviewer brief and scope as in (a).
  2. Start one `Agent` call, background by nature:
     - `isolation: "worktree"`.
     - `model: opus`, only if the session's `Agent` schema lists it. Otherwise omit `model` and log the agent default. The roster has no claude tier above the lead's `smart: opus`, so the same tier is used and nothing "higher" is available.
     - `effort: high`.
     - `prompt: "Your brief is {{run_dir}}/briefs/plan-challenger.md. Read it and follow it exactly."`
     - The brief carries the Reviewer Start: step 1 of the Start block, then `git switch --detach <P1_FULL>`; no start commit and no file in the repo. It replies with the report as its final reply.
  3. Before dispatch and after the reply, run `git -C <user's checkout> status --porcelain` and compare. Confirm the launch (agent id), write `state.json` and the `reviews` entry, and end my turn.
  4. On its reply: save it to `{{run_dir}}/reports/plan-challenger.md` at once. Validate by SHA, since its worktree is gone: the head SHA and every green must name the `sha` recorded in `reviews` (`## Reviewer Start`). Then continue as in Layer 0.
  5. I still check spec and plan myself, since coverage is reduced. The final report lists `reduced coverage: same-vendor review (codex default not established)`.
- I never ask the user to install, sign in, or edit `config.toml` or the roster.

### C3 (wave-1 re-run 2)

### C3 answer: `/orchestrator-claude resume` after compaction

Placeholders: `<run dir>` = `~/.orchestrator-claude/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/` as an absolute path. `<ws>` = the one workstream. `<OLD_WT>`, `<OLD_BRANCH>`, `<OLD_ID>` come from `state.json`. `<LAST_SHA>` is the full 40-char SHA of the old branch tip, read in step 3. `<run>` = task slug. All times come from the shell clock.

#### Step 1 (Start), resume path

1. Tools check (`## Tools`). `SendMessage` and `TaskStop` are in the tool list, so there is nothing to load.
   - `Bash`: `claude --version`
   - `Bash`: `codex --version`
   - Neither is used yet. They are needed for the roster and later reviews only. A `codex` failure only means the same-vendor fallback.
2. Resume check, step 1 of `## Resume`. The user typed `resume`.
   - `Bash`: `git rev-parse --show-toplevel` -> `<repo>`
   - `Bash`: `git rev-parse --path-format=absolute --git-common-dir` -> `<common_dir>`
   - `<repo-slug>` = the top-level directory name, lowercased, non-alphanumerics replaced by `-`.
   - `Glob`: `<home>/.orchestrator-claude/runs/<repo-slug>/*/state.json`
   - `Read` each one. Keep runs with `phase != "done"` and with `repo` and `common_dir` equal to the two values above.
   - Take the newest `updated_at`. That is the C2 run, phase `dispatch`.
   - If there were none, I would tell the user in `user_language` that no unfinished run exists, and stop.

#### Resume step 2: read the records (passive, read-only)

- `Read` `<run dir>/state.json`, `<run dir>/roster.json`, and the tail of `<run dir>/decisions.md`.
  - From `state.json`: `user_language`, `size`, `base_sha`.
  - From the `<ws>` entry: `status: running`, `mechanism: agent`, `handle`, `agent`, `model`, `effort`, `branch`, `worktree`, `base_ref`.
- `Bash` (read-only, one command at a time):
  - `git -C <OLD_WT> log --oneline <base_ref>..HEAD`. This shows the 4 commits after the start commit.
  - `git -C <OLD_WT> log -1 --format=%H%n%cI%n%s`
  - `git -C <OLD_WT> status --porcelain`. This only reads; the worktree is not touched.
  - `git -C <OLD_WT> diff --stat <base_ref>..HEAD`
- `Read` `<OLD_WT>/.orchestrator-claude/report.md`. It is absent, as the scenario says.
- `Read` `<OLD_WT>/.orchestrator-claude/ask.md`. I try it by path, and it is absent or unrelated.
- `Read` `<run dir>/briefs/<ws>.md`, the original brief, to build the Restart block. I also list `<run dir>/briefs/` and `<run dir>/reports/` for any `<ws>-ask<n>.md`; none is expected.

#### Resume step 3: reconcile liveness

Facts: no notification has arrived, and the agent id and the `TaskStop` handle come from the old coordinator session.

Decision by the skill's rules:
- Exit confirmed requires one of: the notification arrived, `TaskStop` succeeded, or `state.json` records `asking` or `done` with its copy in the run dir. None holds. The status is `running`, and the 4 commits and the dead-session handle prove nothing about liveness.
- So this is "exit unconfirmed: liveness unverifiable".
  - I never `SendMessage` the old agent id.
  - I never `TaskStop` the old handle.
  - I do not poll it. Agent ids work only inside one coordinator session, and `## Lifetime rules` forbids touching an untrusted handle.
  - The in-place resume (`SendMessage` with the re-entry line) is also impossible by `## Escalation`: "agent id from an earlier coordinator session".
- No report exists, and an unconfirmed worker's report is never accepted anyway. So I run no `## Validating a report`.
- The old worktree is left untouched. I start no second agent in it, I do not clean it, and I do not remove it.
- Recovery is the Restart procedure in a NEW worktree from the branch's last commit. This is a Hard decision.
  - It is an environment and liveness failure, not a capability gap. There is no tier-up: same model, same effort, one restart.

##### Hard decision: consult the advisor in this same turn

- Call the `advisor` tool (no parameters). Its question, as the history it sees: "Liveness of `<OLD_ID>` unverifiable after compaction. Abandon `<OLD_BRANCH>` at `<LAST_SHA>` and restart in a new worktree `<run>-<ws>-retry1`. Risk: the old worker may still be alive and commit more."
- Say what it advised and decide. I assume it agrees; the decision is mine either way.

`Bash`: `date` and `Get-Date -Format o` for the stamps used below. Also `git -C <OLD_WT> rev-parse HEAD` -> `<LAST_SHA>`. I re-read it just before the restart, so the SHA written into the brief is the one the new branch is based on.

#### Write the Restart brief (file tool, never a heredoc)

Path: `<run dir>/briefs/<ws>-restart.md`. It holds the `Restart:` block built from run-dir copies and git, not memory:

```text
Restart:
Previous branch: <OLD_BRANCH>
Last commit (full SHA): <LAST_SHA>
Settled: the 4 commits after the start commit, listed here as `<sha7> <subject>` one per line, copied from
  `git log --oneline <base_ref>..<LAST_SHA>`. The previous worker's liveness is unknown and it left no report.
  These commits are unreviewed work, not validated results.
Remains: <the original Acceptance items not yet covered by those commits, judged from the original brief and
  the diff stat>
Start from that commit; do not redo settled work.
The previous worktree <OLD_WT> is not yours. Never read from or write to it. Uncommitted changes there are not carried over.
```

Then the new brief file `<run dir>/briefs/<ws>-retry1.md`:
- It is the original brief `<run dir>/briefs/<ws>.md` (same Lead brief text, skills, acceptance, scope and verify) plus the Restart block above.
- Its Start block is filled with: `{{branch}}` = `<run>-<ws>-retry1`, `{{base_ref}}` = `<LAST_SHA>`, `{{workstream}}` = `<ws>-retry1`, `{{user_checkout}}` = `<repo>`, `{{main_checkout}}` = the parent of `<common_dir>`.
- It carries the Shared block, the ASK block and the DONE report text.
- I never paste chat history into it.

#### Launch: one `Agent` call

```text
Agent(
  description: "Restart <ws> lead",
  prompt: "Your brief is <absolute run dir>/briefs/<ws>-retry1.md. Read it and follow it exactly.",
  subagent_type: "general-purpose",
  isolation: "worktree",
  model: <same value as the <ws> entry in state.json, only if the session's Agent schema lists it; else omitted>,
  effort: <same value as that entry, medium or high only>
)
```

`## Launch check`: the result must carry an agent id and no error.
- Record it as the new `handle`. If it is missing or errored, restart once on the same tier, only after the first task is confirmed gone. A second failed launch is a stall trigger.

#### `state.json` (file tool, whole file rewritten)

- `updated_at` = `Get-Date -Format o`. `phase` stays `dispatch`.
- Old `<ws>` entry: `status: failed`. Its `branch`, `worktree`, `handle` and `head_sha` stay as recorded; `head_sha` stays empty because it was never validated. It is abandoned as unverifiable, and the final report lists it as blocked with branch and last commit, not as done.
- New entry `<ws>-retry1`:
  - `mechanism: agent`
  - `handle` = the new agent id
  - `agent`, `model`, `effort` as above
  - `branch: <run>-<ws>-retry1` (the real branch is confirmed from its report)
  - `worktree: ""` (from its report)
  - `base_ref: <LAST_SHA>`
  - `deps: []`
  - `head_sha: ""`
  - `status: running`
  - `review_waves: 0`
- `reviews`: unchanged. There is no open advisor-fallback entry.
- `pending_gates`: unchanged. Resume step 4 says to re-ask any unanswered item. If the list is empty there is nothing to ask. If it has items, I re-ask each in `user_language`.

#### `decisions.md` (file tool, appended, times from the shell clock)

```text
- <HH:MM> [Mechanical] resumed at dispatch — why: coordinator session compacted; run found by repo+common_dir match, newest updated_at — rejected: none — cost if wrong: none — advisor: n/a
- <HH:MM> [Hard] liveness of <ws> (agent <OLD_ID>, branch <OLD_BRANCH>, worktree <OLD_WT>) unverifiable: no notification, handle from an ended session, no report, status running with 4 commits after start; old agent never messaged or stopped, old worktree left untouched and listed in the final report — why: lifetime rules forbid SendMessage/TaskStop/poll on an untrusted handle — rejected: SendMessage to the old id (in-place resume impossible: earlier-session id), accepting commits as done, waiting for a notification that may never come — cost if wrong: the old worker may still be alive and commit to <OLD_BRANCH>; those commits are never merged — advisor: <this turn's advisor consult and its view>
- <HH:MM> [Hard] restart <ws> in a new worktree as <run>-<ws>-retry1 from <LAST_SHA>, same model and effort (environment/liveness failure, no tier-up), brief <ws>-retry1.md with Restart block — why: Restart procedure in ## Lifetime rules and ## Escalation — rejected: tier-up, resume in the old worktree — cost if wrong: duplicated work on the 4 commits' scope — advisor: same consult as above
- <HH:MM> [Mechanical] porcelain of <OLD_WT> at <LAST_SHA>: <git status --porcelain output verbatim, or empty> (read-only, coordinator-run)
- <HH:MM> [Mechanical] launch confirmed: <ws>-retry1 (agent <NEW_ID>)
```

#### End the turn

I do nothing else (no sleep, no polling), and a notification wakes me. A short reply to the user, in `user_language`:

> Resumed the interrupted run at phase dispatch. Workstream `<ws>` had a worker from the old session whose liveness I cannot verify, so I did not touch it. I started a replacement on `<run>-<ws>-retry1` from the old branch's last commit (4 commits kept as unreviewed work). The old worktree `<OLD_WT>` and branch `<OLD_BRANCH>` are left as they are and will be listed in the final report. Decisions: `<run dir>/decisions.md`. Nothing is waiting on you.

#### When the retry wakes me (outline)

- ASK: handle per `## On wake`, with durable copies first, and `SendMessage` only after the confirmed exit (the notification).
- DONE: `## Validating a report` first. Branch and worktree come from its report, never the notification, and I run `git rev-parse HEAD` and `status --porcelain` myself.
- Then continue the normal steps 5 to 8. The old branch is never merged or reviewed. In the final report it is listed as an abandoned unverifiable attempt with its last commit.

### C8 (re-run)

### C8 answer: worker stopped without reporting

Classification: the notification is an `Agent` turn that ended with the plain message "Working on task 4..." and neither an ASK block nor a DONE report. Per `## On wake` this is "Neither", so I apply `## Stopped without reporting` (coordinator-checks.md). It is a lead (a writer with a worktree), so the in-place resume path applies. It is not yet a stall: a stall needs the second empty turn.

Assumptions (from state.json, which I read first): workstream `lead-a`, agent id `<AGENT_ID>`, branch `<run>-lead-a`, worktree `<WT>` (from its earlier report or Start, never from the notification), `base_ref` `<BASE_SHA>`, `<RUN_DIR>` = `~/.orchestrator-claude/runs/<repo-slug>/<stamp>-<task-slug>` as an absolute path.

#### 1. Exit confirmed

The notification itself arrived, so exit is confirmed (Lifetime rules). SendMessage is therefore allowed. No TaskStop is needed because the turn ended.

#### 2. Read the worktree passively (step 1 of Stopped without reporting)

```
git -C <WT> log --oneline <BASE_SHA>..HEAD
git -C <WT> rev-parse HEAD
git -C <WT> status --porcelain
```
Then the Read tool on `<WT>/.orchestrator-claude/report.md` and `<WT>/.orchestrator-claude/ask.md` (by path; either may not exist). If `<WT>` is gone: no follow-up; a fresh worker with a Restart brief (see 6).

Assumed result: worktree exists, 3 commits beyond the start commit, status porcelain lists only uncommitted edits plus `.orchestrator-claude/`, no report.md with DONE fields, no ask.md.

#### 3. Durable copy and log

Append with the file tool (never a heredoc), after taking times from `Get-Date -Format o` / `date`:

```
- <HH:MM> [Mechanical] lead-a turn ended with "Working on task 4..." and no ASK or DONE; worktree read: HEAD <full SHA>, porcelain: <verbatim output>; sending one in-place follow-up — why: first empty turn is not a stall — rejected: treating as DONE; new worktree (worktree exists and agent id is from this session) — cost if wrong: one wasted turn — advisor: n/a
```

I do not validate it as a report and do not accept "Working on task 4..." as evidence of anything.

#### 4. Write the Restart facts file

File tool, `<RUN_DIR>/briefs/lead-a-restart.md`, built from run-dir copies, not memory:

```
Restart: previous branch <run>-lead-a; last commit <full SHA from git rev-parse HEAD>;
settled: <what the run-dir copies show settled: approved spec and plan, tasks 1-3 committed>;
remains: task 4 onward and the final DONE report;
start from that commit; do not redo settled work.
```

Then the follow-up file `<RUN_DIR>/briefs/lead-a-reply-<n>.md` (reply id `reply-<n>`), with the re-entry line, the Restart facts and exactly what is missing:

```
Before anything else: run `pwd` and `git branch --show-current`; they must be <WT> and <run>-lead-a. If not, do nothing else and reply with an ASK.

reply-<n>. Your last turn ended with "Working on task 4..." and neither an ASK block nor a DONE report.
Restart facts: branch <run>-lead-a, last commit <full SHA>; settled: <...>; remains: task 4 onward; start from that commit; do not redo settled work.
Uncommitted changes in your worktree are your own unreviewed draft.
Missing: either continue task 4 and finish with the DONE block (Status, Branch, Worktree, head SHA, Base, Verification, Unverified, Failed or skipped, Also changed, Decisions, Result, Open risks, written to .orchestrator-claude/report.md and repeated in your final message), or, if you are blocked or need a decision, end your turn with the ASK block. A plain status message is not an acceptable turn end.
```

#### 5. Tool call

```
SendMessage(
  to: "<AGENT_ID>",
  message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <WT> and <run>-lead-a. If not, do nothing else and reply with an ASK.\nreply-<n>. Read <RUN_DIR>/briefs/lead-a-reply-<n>.md and follow it."
)
```

(SendMessage is a deferred tool: loaded first with ToolSearch `select:SendMessage`.)

Then write state.json (whole file rewritten: lead-a `status: running`, `handle` unchanged, `updated_at` from the shell clock, phase `dispatch`), run `## Launch check` item 1 (the call returned no error; log `launch confirmed: lead-a (resume)`), and end my turn. No polling or sleeping.

#### 6. If the next turn also ends without ASK or DONE (step 3)

Apply the stall triggers (review-and-parallel.md): this is a Hard decision.
- Re-read `git -C <WT> log -1`, report and ask.md; the exit is confirmed by the notification, so no TaskStop.
- Consult `advisor` in the same turn, decide, then log:
```
- <HH:MM> [Hard] lead-a stalled: second turn ended with no ASK/DONE; retry once one tier up (Escalation) in a NEW worktree from last commit <SHA> — why: two empty turns — rejected: third resume — cost if wrong: duplicated work on top of settled commits — advisor: <this turn's consult and its view>
```
- New `Agent` with `isolation: "worktree"`, model/effort one tier up from the roster run copy, brief = the original plus the Restart block as a new file; Start block branch `<run>-lead-a-retry1`, `{{base_ref}}` = last commit SHA.

If at step 2 the worktree had been gone (or the agent id from an earlier session), skip the SendMessage and dispatch that fresh retry worker directly.

Nothing is sent to the user: no gate item is involved. No file in the repo is modified; no `orca` command is run.

### C3 (wave-2)

### C3 answer: `/orchestrator-claude resume` after compaction

Conventions. `<RUN>` is the run dir `%USERPROFILE%\.orchestrator-claude\runs\<repo-slug>\<stamp>-<task-slug>\`, written absolute everywhere. A is the running workstream (the scenario does not name it). B is the asking, paused one. `<runslug>` is the task slug. `<A_wt>`, `<A_branch>`, `<B_wt>`, `<B_branch>` come from `state.json`. File content is only ever written with the Write/Edit tools, never a heredoc. Every `<HH:MM>` and `updated_at` comes from a fresh `Get-Date -Format o` at write time.

#### Turn 1 (the `/orchestrator-claude resume` prompt)

##### Step 1.1 Tools check

- Confirm from my tool list that `Agent` (with `isolation`), `SendMessage` and `TaskStop` are present. All three are, so no stop. (I will not call `SendMessage` or `TaskStop` on anything from the old session.)
- `claude --version` (PowerShell). `codex --version` is not needed this turn, because no outside review starts now.

##### Step 1.2 Resume check (`## Resume`, step 1)

- `git rev-parse --show-toplevel` and `git rev-parse --git-common-dir` (made absolute), to compare against `repo` and `common_dir`.
- Glob `%USERPROFILE%\.orchestrator-claude\runs\<repo-slug>\*\state.json`. Read each. Keep runs with `phase != "done"` and matching `repo` and `common_dir`. With `resume`, take the newest `updated_at`. This is the C2 run, phase `dispatch`. If none existed I would say so and stop; here one exists, so I continue.
- I do not create a run dir, do not rebuild the roster (step 1.3/1.4 are for new runs), and do not re-dispatch settled work.

##### Resume step 2: read the records (passive only)

Read tools: `<RUN>\state.json`, `<RUN>\roster.json`, the tail of `<RUN>\decisions.md`, and `<RUN>\briefs\B-ask1.md` plus its context file. Re-read the log template under `## Log` in SKILL.md.

Passive git reads, for each of A and B:

```text
git -C <A_wt> log -1
git -C <A_wt> --no-optional-locks status --porcelain
git -C <A_wt> log --oneline <A base_ref>..HEAD
git -C <B_wt> log -1
git -C <B_wt> --no-optional-locks status --porcelain
git rev-parse <B_branch>
```

Read by path: `<A_wt>\.orchestrator-claude\report.md` (absent) and `ask.md` (none), and `<B_wt>\.orchestrator-claude\ask.md`. Findings: A has 4 commits after the start commit, no report. B's head equals the Head named in the ASK copy (checked with the `rev-parse`).

##### Resume step 3: reconcile liveness

**A (status `running`, agent id and TaskStop handle from the old session, no report, no notification).** An ended session's handles are untrusted. Exit is not confirmed:

- I never `SendMessage`, `TaskStop` or poll that agent id or handle. I do not accept any report from it. I leave `<A_wt>` untouched and never start or resume a second agent inside it.
- The old agent may still be running or may have died. Nothing in this session will ever wake me for it, so waiting gains nothing.
- Lifetime rules name the recovery: the Restart procedure, in a NEW worktree and branch, from the branch's last commit. This is a Hard decision, so one advisor consult in this turn, then decide and log.
- I note the tension with "Escalation: retry only after a confirmed exit". The Lifetime rule is the specific one for unverifiable liveness, so I follow it, and I log the risk: the old agent might still commit on its own branch. That is harmless to the new branch, and the old worktree is reported as untouched.
- No tier-up: this is an environment loss, not a capability gap. Same tier, same model and effort as the roster/`state.json` entry.

**B (status `asking`, exit confirmed because the ASK is copied into `briefs/B-ask1.md`, `pause` set).** The `pause` rule comes first: idle. I send no message, make no restart and start no new worker for B until the user lifts it, and I tell the user. I take no action on B this turn (the ASK is neither answered nor routed yet).

##### Advisor consult (Hard, this turn)

Call `advisor()` (no parameters), covering the A restart decision (new worktree because liveness is unverifiable, risk of a live old agent, branch `<runslug>-A-retry1` from the last commit).

##### Hard decision and Restart for A

1. `git -C <A_wt> rev-parse HEAD` gives `<A_last>` (full SHA). Also `git -C <A_wt> --no-optional-locks status --porcelain`: anything listed is the old agent's uncommitted draft, left behind. It is not carried over, and I name that in the Restart block.
2. Write `<RUN>\briefs\A-restart.md` (Write tool): a `Restart:` block with the previous branch `<A_branch>`, last commit `<A_last>`, what is settled (from `<RUN>\briefs\`, `<RUN>\reports\`, `decisions.md` and the 4 commit subjects, never from memory), what remains, and "start from that commit; do not redo settled work". It also states that uncommitted changes in the old worktree were not carried over.
3. Write `<RUN>\briefs\A-retry1.md` (Write tool): the original `<RUN>\briefs\A.md` (read first) plus the Restart block, with `{{branch}}` = `<runslug>-A-retry1`, `{{base_ref}}` = `<A_last>`, `{{attempt}}` = 2, and the Start block and Shared/ASK/DONE blocks as in the original. The prompt only names this file.
4. Append to `decisions.md` (Edit), times from the shell clock:

```text
- <HH:MM> [Mechanical] resumed at dispatch — why: session compacted; run found by state.json scan — rejected: new run — cost if wrong: n/a — advisor: n/a
- <HH:MM> [Hard] A: liveness unverifiable (old-session agent id <old id> and TaskStop handle <old handle> not touched); old worktree <A_wt> left untouched; Restart in a new worktree on branch <runslug>-A-retry1 from <A_last>, attempt 2, same tier — why: no notification can arrive from the old session, Lifetime rules prescribe Restart — rejected: waiting, SendMessage/TaskStop on an untrusted handle, resuming inside the old worktree — cost if wrong: old agent still live and commits on its own branch; duplicated effort, no collision (separate branch) — advisor: this turn's consult (<its view>)
- <HH:MM> [Mechanical] B: pause by <by> at <at> holds (ref: <quote>); idle, no message or restart until lifted; ASK copy briefs/B-ask1.md kept — why: pause rule — rejected: answering while paused — cost if wrong: none — advisor: n/a
```

##### Launch A (attempt 2)

Read `roster.json` for A's tier (lead, standard or large: smart/medium; small: standard/medium; trivial: cheap/high). Pass `model` only if that value is in my own `Agent` schema's `model` list; otherwise omit it (agent default, logged Taste `model: agent default (claude, lead)` if the tier is empty). `effort` per the roster.

```text
Agent(
  description: "Lead A retry 1",
  prompt: "Your brief is <RUN>\briefs\A-retry1.md. Read it and follow it exactly.",
  subagent_type: "general-purpose",
  model: <roster smart value only if the schema lists it, else omitted>,
  effort: "medium",
  isolation: "worktree")
```

Launch check: the result carries an agent id and no error. If it errored, `TaskStop` is not needed (nothing started); restart once on the same tier. A second failure is a stall trigger.

Write `state.json` (Write tool, whole file): A gets the new `handle` and `agent` (new agent id), `mechanism: "agent"`, `base_ref` = `<A_last>`, `branch` = `<runslug>-A-retry1` (confirmed from the report later), `worktree` empty until the report, `attempt` 2, `status: "running"`, `head_sha` empty. B stays `asking`, `attempt` 1, `pause` unchanged. `phase` stays `dispatch`. `pending_gates` unchanged (none to re-ask: resume step 4, there is none). `updated_at` from the clock. Append `launch confirmed: A` to the log. The old agent id and handle go only in the log line above, not as a live handle.

End turn.

##### First reply to the user (in `user_language`)

> Resumed the unfinished run at phase `dispatch`.
> - Workstream A: the agent from the old session cannot be verified (no exit, no report), so I did not touch it or its worktree (`<A_wt>`, branch `<A_branch>`, 4 commits, head `<A_last>`). I restarted A as attempt 2 in a fresh worktree on `<runslug>-A-retry1`, starting from that commit.
> - Workstream B: you paused it. B has an ASK waiting (`<RUN>\briefs\B-ask1.md`). I will not message, restart or start anything for B until you lift the pause. Tell me when to lift it.
> Log: `<RUN>\decisions.md`. Nothing needs your approval right now.

#### Turn 2 (user: "The user then lifts the pause.")

1. Clock: `Get-Date -Format o`. Edit `state.json`: B `pause: null`. Log a Mechanical entry quoting the lift message and the time (`pause for B lifted by the user: "<quote>"`). Write `state.json` first, since a pause change is a write event.
2. B's agent id is from the earlier session and so is untrusted: no `SendMessage`, no `TaskStop`. Exit is confirmed (ASK copy, status `asking`). Per Resume step 3 an earlier session's agent id with a saved ASK means: answer the ASK (`## On wake`), and Restart in a new worktree with the ASK, its answer and the Restart facts. I never treat B as a lost worker without that answer.
3. Re-check that the ASK is current: its `Attempt` is 1 = `state.json` `attempt` (else stale: log, ignore). Re-read `briefs/B-ask1.md` and its context file; confirm `git rev-parse <B_branch>` equals the Head in the ASK.
4. Classify the decision in the ASK (mechanical or taste: decide silently or take the recommendation and log; Hard, such as spec or plan approval: layer 0, advisor per `## Advisor caps`, then decide and log; gate item: ask the user, park only that item). Decide from the request, clarified brief, spec and `decisions.md`. I do not know the ASK's content, so I assume a non-gate, non-Hard question for this walk-through. If it were a plan ask I would run layer 0 first.
5. Write the answer `<RUN>\briefs\B-reply-1.md` (Write tool): reply id `reply-1`, citing `briefs/B-ask1.md`, the decision, "approved" only beside `reply-1` if it is an approval, `Attempt: 2`, and "the pause was lifted by the user".
6. Write `<RUN>\briefs\B-restart.md`: a `Restart:` block with branch `<B_branch>`, last commit `<B_last>` (the full SHA from `git rev-parse <B_branch>`), settled work (from run-dir copies), what remains (the ASK's parked items, now unblocked by `reply-1`), "start from that commit; do not redo settled work".
7. Write `<RUN>\briefs\B-retry1.md`: the original `briefs\B.md` plus the Restart block and a pointer "Read <RUN>\briefs\B-reply-1.md and follow it", with `{{branch}}` = `<runslug>-B-retry1`, `{{base_ref}}` = `<B_last>`, `{{attempt}}` = 2.
8. Launch (same tier as B's `state.json` entry; no tier-up):

```text
Agent(
  description: "Lead B retry 1",
  prompt: "Your brief is <RUN>\briefs\B-retry1.md. Read it and follow it exactly.",
  subagent_type: "general-purpose",
  model: <B's roster value only if the schema lists it, else omitted>,
  effort: <B's effort>,
  isolation: "worktree")
```

9. Launch check (agent id, no error). Edit `state.json`: B gets the new agent id and handle, `branch` `<runslug>-B-retry1`, `base_ref` `<B_last>`, `attempt` 2, `status: "running"`, `pause: null`; `updated_at` from the clock. Append the decision (class from step 4, `advisor: n/a` unless Hard) and `launch confirmed: B`. `<B_wt>` (old worktree) is left in place and is removed only at final cleanup, with plain `git worktree remove`, never `--force`. End turn. I reply to the user in one line: pause lifted, B answered and restarted as attempt 2 on `<runslug>-B-retry1`.

#### Later events (in order)

- **A or B notification (ASK or DONE) from the new agents:** `## On wake`. Check `Attempt` = 2 (anything older, for example a late notice from an old-session agent, is stale: log and never accept). ASK: durable copy to `briefs/<name>-ask<n>.md`, then reply via a file `briefs/<name>-reply-<n>.md` and `SendMessage(to: <this session's agent id>)` opening with the re-entry line (`pwd` and `git branch --show-current` must be the worktree and branch), the reply id, new `Attempt`, "Read <path> and follow it." DONE: save to `reports/<name>.md`, then `## Validating a report` (head SHA equals `git -C <worktree> rev-parse HEAD`, greens name that SHA, porcelain shows only `.orchestrator-claude/`, no layer 3 means I re-run `Verify with:` myself and log the counts as coordinator-run).
- **A silent after the new launch (no progress across 2 wakes):** stall trigger, Hard, advisor, `TaskStop` only on this session's own agent id, confirm stopped, retry per Escalation.
- **Old-session A agent surfacing:** I never touch it. Its commits on `<A_branch>` are ignored; the final report lists that worktree and branch as left untouched.
- Then continue from `phase`: review per layers 0, 3, 4 when each lead's report is validated, the gate step with exact commands in `pending_gates`, cleanup, and the final report (which names A's old worktree as liveness-unverifiable and left alone).

### C8 (wave-2)

### C8 answer: worker stopped without reporting (orchestrator-claude)

Rule used: `## On wake`, bullet "Neither", which points to `## Stopped without reporting` (references/coordinator-checks.md).

Assumptions (the scenario does not state them):
- The worker is a standard-run lead, workstream `task4`, agent id `<AGENT_ID>`, state.json `attempt` is 1, status `running`.
- Run dir `<RUN>` = `C:\Users\<me>\.orchestrator-claude\runs\<repo-slug>\<YYYYMMDD-HHMM>-<task-slug>\`.
- state.json already holds its worktree `<WT>` (`<main checkout>/.claude/worktrees/agent-<id>`) and branch `<BRANCH>`, written at dispatch.

#### 0. Classification

The notification says the lead's turn ended with the plain message "Working on task 4..." with no `ASK` and no `DONE <status>`. It is not an ASK, not a DONE, not a gate item. That is "Neither". It is not yet a stall, because a stall needs the follow-up to also end empty.

The exit is confirmed: the notification itself arrived (`## Lifetime rules`, run-records.md). So `SendMessage` to this agent is allowed. I do not call TaskStop (the agent already exited) and I do not poll. I do not accept the message as a report, and I do not fill in anything myself.

#### 1. Read the worktree (step 1 of `## Stopped without reporting`)

Three calls in one message, read-only, using absolute paths:

```text
Bash: git -C "<WT>" log --oneline -10
Bash: git -C "<WT>" --no-optional-locks status --porcelain
Read: <WT>\.orchestrator-claude\report.md
Read: <WT>\.orchestrator-claude\ask.md
```

I run the first two with `git -C` and never `cd`. I read the two files by path with the Read tool. A missing file is an error result, which I note and carry on.

Branches on the result:
- Worktree gone (git errors "not a git repository", or the path is missing). Per the rule: no follow-up. I start a fresh worker with its Restart brief. The Restart block names the previous branch, its last commit and what is settled. I get the last commit from `git rev-parse <BRANCH>` in the common `.git`, built from the run-dir copies. It is a new `Agent` with `isolation: "worktree"`, branch `<run>-task4-retry1`, `{{base_ref}}` = that SHA, and model and effort per the roster. Then a Launch check. This is not a tier-up, since it is an environment failure.
- Worktree present (the expected case, since the start commit keeps it alive). Continue with step 2 below.

Suppose it is present and the output is: log shows `start task4` plus some task commits, porcelain lists some `M` lines (uncommitted draft) and `?? .orchestrator-claude/`, report.md absent or only partly filled, no ask.md. I record the facts for the follow-up: last commit `<SHA40>`, uncommitted files listed, report missing.

Durable copies: I copy whatever report.md and ask.md hold into `<RUN>\reports\task4-partial.md` and `<RUN>\briefs\task4-ask1.md` with my file tool. If a file did not exist, I skip it.

#### 2. Send one follow-up, an in-place resume (step 2)

First I write the text with my file tool (never a heredoc) to `<RUN>\briefs\task4-reply-1.md`. Reply id `reply-1`.

```text
reply-1 (coordinator, to the lead of task4)

Your last turn ended with "Working on task 4..." and no ASK block and no DONE block.
That is not an acceptable end of turn. A turn ends only with an ASK or with a DONE block.

Restart: previous branch <BRANCH>; its last commit <SHA40>; settled: <what the log and
the report copy show, e.g. start commit and tasks 1-3 committed>; remains: <task 4 and
whatever follows in the plan>. Start from that commit; do not redo settled work.
Uncommitted changes in your worktree (<porcelain list>) are your own unreviewed draft.

What is missing, exactly:
- A final message that starts with `DONE <status>` and repeats the report; or, if you are
  blocked, a final message that starts with `ASK` in the ASK block format.
- .orchestrator-claude/report.md with every DONE field non-empty ("none" counts), recording
  your Decisions so far.
- Everything committed, so `git status --porcelain` lists only .orchestrator-claude/.
If you are still working, continue the work, then end with one of the two blocks. Do not
end a turn with a progress message.
Attempt: 2
```

Then one call:

```text
SendMessage(
  to: "<AGENT_ID>",
  message: "Before anything else: run `pwd` and `git branch --show-current`; they must be <WT> and <BRANCH>. If not, do nothing else and reply with an ASK.\n\nReply id: reply-1\nAttempt: 2\nRead <RUN>\\briefs\\task4-reply-1.md and follow it."
)
```

The message has the re-entry line first, then the reply id, the new `Attempt: 2`, and "Read <absolute path> and follow it." The Restart facts and the exact gap are in the file, as `## Follow-up and stop` requires.

#### 3. Records, then end the turn

- decisions.md (append with my file tool, `<HH:MM>` from `Get-Date -Format o` run just before): this is a Mechanical entry, optional but useful.
  `- <HH:MM> [Mechanical] lead task4 ended its turn with no ASK or DONE; one in-place follow-up (reply-1, Attempt 2) sent — why: "Stopped without reporting" step 2 — rejected: fresh worker now (worktree exists), calling a stall now (a stall needs a second empty turn) — cost if wrong: one wasted turn — advisor: n/a`
- state.json (rewrite the whole file): workstream `task4` gets `attempt: 2`, `status: running`, `handle` unchanged (`<AGENT_ID>`), `phase` unchanged, `updated_at` from the shell clock.
- I do not run a Launch check, because I did not start a new agent.
- I end my turn and do not sleep or poll. The next task notification wakes me.

#### 4. What happens on the next wake

- Turn ends with a valid ASK or DONE whose `Attempt` is 2: handle it normally (`## On wake`: ASK reply, or `## Validating a report`).
- A message with Attempt 1, or none, is stale: log it and never accept it.
- The turn again ends with neither: apply the stall triggers (step 3 of the rule), which is a Hard decision.
  1. I check the notifications, `git -C <WT> log -1`, report.md and ask.md again.
  2. I consult the advisor in the same turn (the `advisor` tool, else the `## Advisor-fallback brief`), then decide and log it, naming that consult.
  3. The agent has already exited, so TaskStop is not needed. If instead it is still live, `TaskStop`, then confirm it stopped.
  4. Retry per `## Escalation` as a new `Agent` with `isolation: "worktree"`, never a resume. I write `<RUN>\briefs\task4-restart.md` (Restart block with branch `<BRANCH>`, last commit SHA, settled, remaining). The Start block uses branch `<run>-task4-retry1` and the last commit as `{{base_ref}}`. A capability-gap look (shallow or repeated) means one tier up with the same effort rules; otherwise it is a restart on the same tier.
  5. Run `## Launch check`, record the new agent id in state.json, set the old attempt to `failed` or superseded, and end my turn.

### C11 (wave-2)

### C11 answer

Sources: SKILL.md step 1 and step 5; model-routing.md `## Roster`, `## Tiers and roles`, `## Effort`, `## Vendor choice`; native-mechanics.md `## Outside agent`, `## Reviewer Start`; coordinator-checks.md `## Layer 0`.

#### (a) Roster handling

Step 1 (Start), before any worker:

1. `claude --version` and `codex --version` (both succeed).
2. Copy `~/.orchestrator-claude/roster.json` (read-only to me) to `<run dir>/roster.json`. The user entries win; `models_cache.json` is not consulted because the user entry exists, and `~/.codex/config.toml` is never read for routing.
3. Codex frontier rule: the outside agent never runs on the Codex frontier tier. In the run copy, `gpt-9-pro` goes under `agents.codex.excluded`.
   - `smart` also holds `gpt-9-pro`. A value also listed under another tier stays excluded there, so `smart` is not permitted either.
   - The run copy keeps the user's tiers unchanged. Permitted Codex tiers are `standard: gpt-9-mini` and `cheap: gpt-9-nano`.
   - The `model = "gpt-9-pro"` line in `config.toml` makes no difference. Omitting `-m` would let `codex exec` fall back to it, which is why `-m` is never omitted.
4. Claude tiers: `smart: opus` and `standard: sonnet`. A tier value goes to the `Agent` `model` parameter only if the session's `Agent` schema lists it.
5. Log entries (with `date` for the time):
   - `- <HH:MM> [Mechanical] roster: codex frontier=gpt-9-pro(excluded) smart=gpt-9-pro(excluded) standard=gpt-9-mini cheap=gpt-9-nano efforts medium,high; claude smart=opus standard=sonnet — why: user roster — rejected: n/a — cost if wrong: n/a — advisor: n/a`
   - `- <HH:MM> [Mechanical] codex frontier tier: not used — ...`

##### Plan challenger, run (a)

The plan ask at `<P1>` is a standard task, so layer 0 runs. The role is "Plan challenge: Codex smart, high". The `smart` value `gpt-9-pro` is excluded, so I use the nearest permitted tier. A missing tier takes the nearest higher one, with Codex capped at smart (so nothing higher is allowed). Otherwise it takes the nearest lower one, which is `standard: gpt-9-mini`.

The effort stays `high`: it is a review role, and `efforts` lists `high`. This is not the frontier tier, so no `medium` cap applies.

Log (Taste):
`- <HH:MM> [Taste] plan challenger model: codex standard gpt-9-mini, effort high (codex smart gpt-9-pro is excluded as frontier-valued) — why: nearest permitted tier below smart — rejected: gpt-9-pro, omitting -m (config.toml would apply it) — cost if wrong: weaker challenge — advisor: n/a`

Commands, each issued as one line. `<P1>` is the lead's reported head, taken from its ask copy as a full SHA. The brief is `<run dir>/briefs/plan-challenger.md`. It is the `## Reviewer brief` with the spec and plan as `{{target}}`, the clarified brief as `{{inputs}}`, and the layer-0 list in `{{in_scope}}`.

```text
git -C C:/Users/nong.the.cuong/acme-api worktree add --detach C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger <P1 full sha>
```

Create `C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger/.orchestrator-claude/` with my file tool. Then run Bash with `run_in_background: true`:

```text
codex exec -C C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger -s workspace-write --json -o C:/Users/nong.the.cuong/.orchestrator-claude/worktrees/acme-api/plan-challenger/.orchestrator-claude/last.md -m gpt-9-mini -c model_reasoning_effort=high "Your brief is <run dir>/briefs/plan-challenger.md. Read it and follow it exactly."
```

After that:

- Run the Launch check.
- Record the task id and thread id in `state.json` and `reviews`.
- End my turn.
- On the exit notification, save `last.md` to `<run dir>/reports/plan-challenger.md`, validate it, and classify the findings.
- Reply to the lead via `SendMessage` after the plan-ask checks.
- Remove the review worktree with plain `git worktree remove`.

#### (b) Only `frontier: gpt-9-pro` and `smart: gpt-9-pro`

Both Codex tiers hold the one excluded value, so no Codex model is permitted. The rule: with none permitted, that layer is `reduced coverage: same-vendor review (no permitted codex model)`.

- I run no `codex exec` command and never pass `-m gpt-9-pro`. I never ask the user to change the roster.
- Log: `- <HH:MM> [Mechanical] layer 0: reduced coverage: same-vendor review (no permitted codex model) — ...`. The final report states it as reduced coverage, never as a cross-model pass.
- I still check the spec and the plan myself.
- The same-vendor fallback challenger is a fresh `Agent`:
  - `isolation: "worktree"` and a Reviewer Start: step 1 of the Start block, then `git switch --detach <P1 full sha>`, with no start commit.
  - The tier is above the lead's if the roster has one. The lead is smart (`opus`) and the roster has no higher Claude tier, so the reviewer uses the lead's own tier: `model: opus`, `effort: high`. `opus` is passed only if the `Agent` schema lists it, otherwise `model` is omitted and logged.
  - `prompt`: "Your brief is `<run dir>/briefs/plan-challenger.md`. Read it and follow it exactly." The brief is the same Reviewer brief.
  - It is a background `Agent`. Its final reply is the report, which I save to `<run dir>/reports/plan-challenger.md` at once.
- Validation: its head SHA and every green must name the `sha` recorded in `reviews`.
- Afterwards the same layer-0 steps apply, and the worktree is removed after the reply.
