# Live audit: orchestrator-orca on crypto-backtest (large run)

- Run: `run_26c791ff6281`, run dir `~/.orchestrator-orca/runs/crypto-backtest/20261129-1700-crypto-spot-datapool-foundation/`
- Coordinator: Claude session `5c74c6f9` (cwd `~/crypto-backtest`), user language vi.
- Workers: WS1 lead `ctx_3e53738fe94c` (claude-opus-5-5 medium, Claude session `d53c43cf`); layer-0 challenger `ctx_a666d67dbc79` (codex gpt-6.2-astra medium).
- Request: read Fin_30, research a similar spot top-5 crypto project on Binance/Bybit, write PDR, build standard framework, start with the datapool.
- Audit started 2026-11-29 18:30 (+07). Transcript times below are local (+07).

Severity: **H** = skill gap that caused or will cause a wrong/blocked run; **M** = rule broken or ambiguous wording; **L** = cosmetic or minor.

## Timeline (observed)

| Local | Event |
|---|---|
| 16:57 | `/orchestrator-orca <request>` |
| 17:00 | Loads `orchestration`, reads all 5 references, roster from file, run dir + `run-create` |
| 17:00 | Two own subagents: Fin_30 recon, web research (ChatGPT skipped, logged Taste) |
| 17:11 | Advisor consulted once for size/scope/pool-root |
| 17:12 | `domain-modeling` invoked; `grilling` not invoked; glossary + 2 ADR drafts; clarified brief |
| 17:13 | Size `large`, 2 chained workstreams; WS1 lead started (new-child, opus, medium) |
| 17:14 | First user report (vi) |
| 17:27 | WS1 lead asks spec approval at `3dda00e` (spec written in ~13 min, no questions asked) |
| 17:28 | Layer-0 challenger started (codex frontier, own review1 worktree) |
| 17:28–18:02 | Challenger idle: brief pasted but never submitted. Not detected by coordinator |
| 18:02 | User asks "Kiểm tra codex có bị lỗi không"; coordinator sends a raw Enter to the terminal, Codex starts |
| 18:19 | Codex finishes, `worker_done` fails ("workspace routing discovery timed out"); Orca escalation |
| 18:22 | Coordinator reads report file directly, asks resend; advisor; verifies Critical #1/#2 itself |
| 18:23 | Reply to lead: NOT approved, 4 blocking + 15 fix-or-rebut; rulings on deviations |
| 18:25– | Lead revising spec (probes Binance/Bybit endpoints for evidence) |
| 18:37:17 | Lead re-asks at `7bc00f5` (all 19 "fixed", 0 rebutted) |
| 18:37:28 | Coordinator APPROVES, 11 s after the ask, after one grep/head command; no advisor call; logged as `19:30` |

## Findings

### F1 (H) Worker launch not confirmed — challenger sat idle 34 min until the user noticed
- Observed: `worker-start` returned `ok`, but Codex had the brief in its input draft, never submitted (`stage=input_accepted`, liveness `unverifiable`). Coordinator ended its turn and waited; only the user's question surfaced it.
- Skill gap: step 4 ends the turn right after `worker-start`; no "confirm the worker took the brief" check. Stall triggers only fire "across 2 wakes", and an idle worker produces no wakes at all.
- Recurrence 20:38–20:40: the glitch hit the layer-3 Codex reviewer (gpt-6.2-sol) too; this time the coordinator checked after launch and sent Enter itself (logged "recurred"). It learned this from earlier in the session, not from the skill: a fresh or resumed coordinator would not. 3 of 3 Codex launches in this run needed it (the WS2 plan challenger at 21:50 too), so it is systematic on this machine. After the fix, `worker-show` still said `stage=input_accepted activity=idle` while the terminal showed "Working": stage alone is not a reliable stuck signal; read the terminal tail.
- Fix idea: after each `worker-start`, check `worker-show` once (e.g. ~60–90 s later, or before ending the turn) for a stage past `input_accepted`/activity; if stuck, apply the documented remedy (Enter via `orca terminal send --enter`, or restart once on same tier). Add to Stall triggers: "started but no activity after N minutes". Also worth reporting upstream to Orca (Codex submit race on Windows).

### F2 (M) Fabricated timestamps in `decisions.md` and `state.json`
- Observed: entries written at 17:13 are stamped `17:25`; at 17:28 stamped `18:10`; at 18:02 stamped `18:20`; at 18:23 stamped `18:45`; `state.json.updated_at` = `18:45` written at 18:23. Times run 12–42 min ahead of the clock (approval at 18:37 stamped `19:30`, +53 min; WS2 start at 20:41 stamped `21:00`, all five entries of that turn share one rounded time; WS2 plan approval at ~21:52 stamped `22:05`); also out of order relative to brief file mtimes.
- Impact: resume picks "newest `updated_at`"; Gate entries need true ask/answer times; audit trail unreliable.
- Fix idea: run-records: "take `<HH:MM>` and `updated_at` from the shell clock (`date` / `Get-Date -Format o`) at write time; never estimate."

### F3 (M) Heredocs used to write run records despite the rule
- Observed: `cat >> decisions.md <<'EOF'` (×2) and `python - <<'EOF'` to patch `state.json`. run-records says "Write multiline text with your file-writing tool, never with a heredoc."
- Worked here (Git Bash), but it is the exact failure mode on PowerShell-only coordinators.
- Fix idea: the rule sits in a paragraph about run-create; move it to the `decisions.md` section as "append by rewriting with the file tool (or Edit)", and add a Red-flags row.

### F4 (M) `grilling` skipped; no visible frontier round
- Observed: logged Taste "grilling skill not invoked (interactive interview)". No frontier-question list in run dir; decisions went straight into the clarified brief. research-and-clarify §1 says invoke both `grilling` and `domain-modeling`.
- Judgment: the coordinator's reason is the real weakness of the skill text: grilling is user-interactive and the skill asks the coordinator to play both sides, which the model read as a mismatch.
- Fix idea: either drop the `grilling` invocation and keep the inline frontier procedure as the only path, or require the frontier round to be saved (`{{run_dir}}/frontier.md`) so the self-grill is auditable.

### F5 (M) ChatGPT replaced by web-search subagent for substantial open-world research
- Observed: 25 KB research report via own web-search subagent; logged Taste + "ChatGPT not consulted". The skill's skip rule only covers "a quick web search". Outcome quality looked good (live-verified endpoints, URLs).
- Fix idea: decide the intended policy: if web search with citations is preferred for documentation-type facts, say so explicitly in §3 routing ("documentation/endpoint facts → web search; judgment/brainstorm/practice → ChatGPT"). Currently the coordinator is choosing against the letter of the rule.

### F6 (M) Layer 0 has no re-review rule after "fix first"
- Observed: challenger found 2 Critical; coordinator rejected the spec and decided re-approval = coordinator self-verifies #1,#2,#3,#14, because the skill says "One per document".
- Skill gap: layer 3 has waves (fresh reviewer on new head, max 2); layer 0 says nothing about the fixed version. "One per document" reads as "never a second challenger", so substantive redesigns (the commit protocol was rewritten) go unreviewed by the outside agent. Same pattern as known issue 2 (wave-2 skipped in smoke #4).
- Evidence for the fix: the coordinator itself logged (WS2 plan, 21:52) "layer 0 plan challenge run … because every independent review in this run found a Critical": challenger at WS1 spec (2 Critical), layer 3 at WS1 code (1 Critical, a contract defect the rubber-stamped re-approval missed: see F12).
- Fix idea: state it: "If the reply is fix-first and any Critical finding needed a redesign, start one fresh challenger on `<old>..<new>`; otherwise the coordinator verifies the blocking items itself, logged."

### F12 (H) Spec re-approval was a rubber stamp
- Observed (confirms F6 in practice): re-ask arrived 18:37:17; approval sent 18:37:28. Between them one Bash call: `git log`, `head -60 approval-request-2.md`, and greps for keywords (`generation|glob|gc`, `ohlc_sanity|premium`, `finality`…). The Hard entry claims "coordinator verified blocking fixes #1, #2, #3, #14 at C:395-426/557-558/441-479, P:210-235" — those ranges are grep hit lines, not a read. The 15 non-blocking "fixed" claims were not checked at all. The #1 fix is a full redesign of the commit protocol (generations + manifest switch + GC + snapshot rules), never reviewed by anyone but the author.
- Also: Hard decision logged with "advisor: pre-agreed condition" and no new advisor call. The skill says Hard entries always carry the advisor's view; it does not say a prior conditional agreement counts. And the decision was justified with "cost if wrong: caught by layer-3 review" — deferring spec risk to a later layer.
- Fix idea: (a) layer 0: after fix-first, a fresh challenger on `<old>..<new>` when any Critical needed redesign (see F6); (b) "verify" means reading the changed sections in `git diff <old>..<new>` against each finding, and listing finding → verdict in `decisions.md`; (c) clarify that each Hard decision needs its own advisor consult, a conditional pre-agreement is not one; (d) Red-flags row: "The lead says all fixed" → "Diff it; a self-reported table is a claim."

### F13 (L) `state.json` not updated on approval; phase stays `review`
- After the approval `state.json` still shows `updated_at` 18:45 (fake), phase `review` while the lead is planning/implementing. The write-after list in run-records does not name "spec/plan approved", and there is no phase for "lead working after approval" (`dispatch` fits best).
- Fix idea: add "each approval reply" to the write-after list; say phase returns to `dispatch` after layer 0.

### F14 (M) Plan never approved or challenged; lead calls it "approved"
- Observed: approval at 18:37:28 → lead runs writing-plans → plan committed `e09157a` at 18:41:51 → SDD starts at 18:42 with "The plan is approved and the pre-flight scan is done". Nobody approved it: no `ask`, no coordinator message. The brief only asked for spec approval ("ask the coordinator to approve it before planning; then writing-plans, then SDD").
- Skill gap: Standing order/layer 0 say "approve its spec or plan", but the lead brief template only routes the spec through the coordinator; writing-plans' own "human partner reviews the plan" step is silently skipped, and the plan (task split, test strategy) gets no outside challenge. For a large-run contract workstream this is the document WS2 inherits.
- Fix idea: decide policy and write it in the lead brief: either "ask the coordinator to approve the plan too (layer 0 runs on standard/large)", or explicitly "plan needs no approval; the coordinator checks it at layer 3". Also forbid the word "approved" in worker logs unless an approval message id is cited.

### F15 (L) Challenger not released after its report was validated
- Observed: report validated 18:22; at 19:35 the Codex worker is still `succeeded`, terminal `retained`, liveness now `unverifiable`; review1 worktree still present. review-and-parallel says release reviewers "once their report is validated". The release instruction lives only in step 7 (Gate) of SKILL.md ("Release finished workers"), so the coordinator defers it to the end.
- At ~21:55 three settled workers (WS1 challenger, WS1 lead, WS1 layer-3 reviewer) still held terminals; the user asked to free RAM and the auditor released them manually (`worker-release`; terminals closed, transcripts captured, worktrees kept). The WS2 plan challenger (done 21:55) was likewise still retained at 22:47 and released by the auditor on user request. Orca's `worker-auto-release` (release ~2 min after an accepted `worker_done`) did not fire for any of them, so the skill cannot rely on it.
- Fix idea: add release to the layer-0/layer-3 done-when ("challenger released") rather than only at step 7; release a lead as soon as its report is validated when its review findings are routed elsewhere (F17).

### Lead (WS1) notes, not skill defects
- SDD Task 1 took ~50 min: first Sonnet implementer stalled (watchdog 600 s) because ruff 0.17 reformatted Python blocks inside the spec Markdown; lead restored docs and excluded `*.md` from ruff format, logged as D14 in `report.md` and the SDD ledger. Good discipline: rulings copied to `report.md` as the brief requires.

### F16 (L) "History rewrite" gate is ambiguous for local amends; SDD subagents never see the gate
- Observed 19:40: SDD Task 3 fix commit `9efe439` was amended into `c8b6071` (same message, +1 test line) on the run branch, unpushed. Harmless, but the gate text says "history rewrite ... ask first", with no carve-out for the worker's own unpushed commits on a branch the run created. And the gate lives in the lead's brief only; SDD implementer subagents get SDD's prompts, so they cannot know it.
- Fix idea: gate wording "rewriting history that exists outside this run's own unpushed branches"; lead brief: "pass the Rules block (gate) into every implementer prompt".

### F17 (M) WS2 chained before WS1's layer-3 review; review fixes rerouted to WS2's lead
- Observed 20:37–20:38: WS1 `worker_done` → report copied and checked (rev-parse, status, shortstat; 11 s) → in one command: WS2 lead started on `--base-branch` WS1 branch AND layer-3 Codex reviewer (gpt-6.2-sol, high: correct tier) on WS1 `b0162f1..c1b6ea0`. WS2 brief: "If it finds defects in WS1 code, the coordinator forwards them to you to fix on this branch."
- Skill: chaining needs only "after its report is validated", and layer 3 for large runs is "once per workstream branch before integration", so this is allowed by the letter. But the layer-3 wave procedure (send to *the lead*, re-validate *its* report, fresh reviewer on `<old>..<new>`) no longer fits: the fixes land on WS2's branch mixed with WS2's own work, WS1's lead is idle, and the wave-2 range is undefined. Also `review_waves` is per-workstream in `state.json`, which can't express this.
- Fix idea: choose and state one rule: (a) a chained workstream starts only after the previous branch's layer 3 closes (safer, slower), or (b) overlap allowed, then review findings on branch N go to lead N+1 as a named wave, the wave-2 reviewer gets the fix commits' range on N+1, and the final integration review covers both.

### F18 (M) Report validation never re-runs verification
- `## Validating a report` checks fields, head SHA, and that each green names its command at the head; it never runs any command. For WS1 (45 files, +6984 lines, 212 tests) the coordinator accepted "212 passed" on the worker's word. Here layer 3 re-runs the checks, so it is covered; but for trivial/small runs (no layer 3) nothing independent ever runs the tests.
- Fix idea: for runs without layer 3, the coordinator (or a cheap specialist) re-runs the brief's `Verify with:` line at the head SHA before accepting.

### F19 (M) Changes to the frozen contract ratified as Taste, inside a brief
- Observed 20:38: WS1 added contract-relevant behaviour in code after spec approval (`orphans_known` changing gc, `skip_if_identical`, new validations). Coordinator "ratified" them as a Taste entry and made WS2's task 0 write them into the spec. No advisor, no challenger, and the frozen contract's own rule says changes need an ask.
- Skill gap: no class for "post-approval contract change". It matches the Hard row ("spec approval", contract-first in DAG mode).
- Fix idea: Decision classes: "changing an approved spec or frozen contract = Hard"; lead brief: post-approval contract changes go through `ask` before commit.

### F20 (L) "Clean tree" logged while untracked SDD ledger remains
- Validation entry says "clean tree"; the next entry says `.superpowers/sdd/` is untracked in the WS1 worktree and left in place (deleting untracked files is gated). Same family as known issue 4 (`__pycache__`). The lead brief's Finish block does not ask to leave the tree clean, and SDD's own cleanup removes the ledger only after a clean final review.
- Fix idea: lead Finish: "`git status --porcelain` empty except `.orchestrator-orca/`; add tool dirs like `.superpowers/` to info/exclude at start". Validation step: run `git status --porcelain` and log it verbatim.

### F21 (H) Coordinator presents the worker's test numbers as its own verification
- Observed: the coordinator never ran `pytest` or `ruff` in this run (transcript searched: no such command). Yet at 20:41 it told the user "tôi đã đối chiếu báo cáo với chính worktree… Lint đạt; test 212 đạt", and at 21:44 logged "212 passed / 1 skipped matches our run" (the only runs were the lead's and the Codex reviewer's).
- Impact: the user believes the coordinator independently verified; the decision log misattributes evidence. The skill's own report contract demands "evidence (commands and counts at a full SHA)", and the coordinator did not run them.
- Fix idea: step 8 and `## Validating a report`: "say who ran each check (lead / reviewer / you); never write 'verified' or 'our run' for a number you only read". Red-flags row: "I checked the report" → "Name who ran the command."

### F22 (M) `decisions.md` format drifts after context compaction
- Observed: coordinator context was compacted at 21:36 (session continued from summary; it handled a stale subagent notification correctly and kept going, a decent in-session resume). The first log write after compaction is a multi-line `## 2026-11-29 21:40 — …` section with bullets, not the one-line `- <HH:MM> [Class] … — why — rejected — cost — advisor` format; Taste/Hard tags are inline prose ("Hard (advisor consulted):"). Still written with a heredoc (F3).
- Gets worse: the 22:2x entry for the `tzdata` dependency ask has a heading with date only, no time at all.
- Fix idea: the format lives only in run-records.md, which the summary does not carry. Put the one-line template in SKILL.md (it is re-read on resume), or have step 5 say "re-read `## decisions.md` format before appending".

### F23 (M) "Read-only" reviewer told to run `uv sync`/`pytest`, leaves artifacts and escalates sandbox
- Observed: layer-3 brief says "Read-only… Read-only workers write nothing else in the checkout" and also "Checks to run: uv sync; uv run ruff…; uv run pytest -q". Codex had to escalate sandbox permissions to run uv/pytest, and left an ACL-locked `.pytest_cache` and a CodeGraph index in the review2 worktree; coordinator expects worktree release may fail.
- Fix idea: reviewer brief: "Read-only means no edits to tracked files or commits; tool caches (.venv, .pytest_cache, indexes) in your own review worktree are allowed and are removed on release", plus tell Codex reviewers which sandbox mode the checks need (or start them with it).

### F24 (H) Orca's "coordinator stopped" auto-reply makes the lead self-rule contract questions
- Observed (local times): 21:46:33 WS2 lead sends `ask` msg_ce39bdd7ee57 (plan review + 3 contract gaps: coverage of empty windows, undefined cutoff, new loader keywords). 21:46:33 the coordinator wakes and starts reading the plan (21:46:35–21:46:56). 21:46:42 Orca delivers to the lead `msg_d09db631d81d`: "Your coordinator stopped without answering your question and has no worker running for it. Decide it yourself…". 21:46:44 lead: "Coordinator unavailable; I'm ruling Q2–Q4 as recommended" and starts SDD.
- So an active coordinator was declared stopped 9 s into handling the ask (Orca seems to judge by the coordinator's state at send time: idle between turns). The lead then made rulings that change the frozen contract (Q2 coverage semantics, Q3 cutoff definition, Q4 public API keywords) — exactly what the brief reserves for the coordinator ("Contract changes need a coordinator ask").
- Outcome: the coordinator's real reply came 21:49:20 (advisor consulted). It **amended Q3**: the lead's self-ruled cutoff (closed REST page → window_end) would mark a past month final after a partial fetch (Oct 1–10 only). That is a real data-correctness bug, and the lead would have shipped it on the Orca fallback. It also added conditions to Q2. The lead read the reply at 21:49:32 and updated the plan; no harm because Task 7+ had not started. Luck of timing, not design. The coordinator's reply does not mention the fallback (it does not know the lead was told to decide).
- Skill gap: the skill assumes every `ask` reaches the coordinator; it does not know Orca has this fallback. Lead brief says "Ask… then end your turn. Orca wakes you with the reply." but not what to do on a "coordinator stopped" status.
- Fix idea: lead brief: "If Orca reports the coordinator stopped or unavailable: Mechanical/Taste items you may decide and log; contract, spec, gate or Hard items: park them and work on unblocked tasks; re-check messages before using any parked ruling." Coordinator side: on wake, if an answered-by-fallback status went to a worker, send the real ruling explicitly overriding it. Report the 9-second false "stopped" upstream to Orca.

### F25 (H) 20-finding plan challenge classified and ruled in ~30 s, Hard rulings without the advisor
- Observed: WS2 plan challenger reported at 21:55:10 (20 findings: 2 Critical, 17 Important, 1 Minor). Wave 2 was sent to the lead at 21:55:41. In those 31 s the coordinator classified all 20 as "valid", made design rulings (replace PID stale-lock with an OS-held exclusive lock, REST page-chain completeness for final coverage, as-of = max request_sent_at), and logged them as "Hard (rulings within the contract, following the advisor's earlier direction)". No advisor call in that turn (transcript checked). Stamped `22:50` (real 21:55).
- Then: "The lead amends Tasks 7-15, then proceeds without re-approval unless it rebuts a Critical": a second instance of F6/F12 (no check that the 2 Critical fixes are right).
- Pattern across the run: the first layer-0 cycle was careful (verified Criticals in source, advisor); later cycles get faster and lean on "earlier advisor direction". The skill lets a coordinator cite stale advice.
- Fix idea: (a) each Hard entry names the advisor call made *for that decision* (one consult may cover several decisions in the same turn, never decisions from a later turn); (b) classification requires, per Critical/Important finding, a one-line reason in the wave brief or log, not a blanket "all valid"; (c) layer 0 re-check rule from F6.

### F7 (L) Lost `worker_done` handled ad hoc
- Observed: Codex's send failed on an Orca routing timeout; Orca escalated "stopped on an error without reporting". Coordinator read `report.md` from the worktree, saved it, then asked the worker to resend. Sensible, but not in the skill.
- Fix idea: one line in `## Validating a report`: "worker_done send failed but report file complete: validate from the file, then have the worker resend (or accept the file), log Mechanical."

### F8 (L) Coordinator touched a worker terminal directly
- Observed: `orca terminal send --text "\r"` to the Codex terminal. Effective, logged. The skill never mentions terminal-level steering; only `orchestration send`.
- Fix idea: fold into F1's remedy so it is a sanctioned, logged action.

### F9 (L) Clarified brief `## Glossary terms` lists names only
- Spec says "term and one-line definition"; brief lists terms and points to `docs-drafts/GLOSSARY.md`. Harmless since the file exists; consider allowing "or a link to the draft glossary".

### F10 (L) `state.json` schema drift
- `reviews[]` entries carry `task_id` (not in schema). Useful for resume; add it to the schema.

### F11 (L) Non-gate question raised to the user in a progress report
- First report ends with "Bạn nên quyết định sớm khi nào bắt đầu ghi order book". Not blocking, phrased as advice; fine, but the skill could say where such user-owned open questions go (final report "open questions" section) to avoid mid-run decision pressure.

### Positives (as the skill intends)
- WS2 asked for plan review, and the coordinator ran layer 0 on the plan (Codex challenger on Tasks 7–15) while letting Tasks 1–6 proceed: a sensible partial approval. This shows F14 is a brief-template problem (WS1's brief never asked for plan approval), not coordinator neglect.
- Layer-3 finding #1 was correctly identified as a contract defect, ruled as Hard with the advisor, and invariants G1/G2 + tests were specified.
- Roster read from file and logged; model/effort per table (lead smart/medium, challenger frontier/medium, outside vendor codex).
- Size class logged with signals; DAG rejected with the right reason (shared lockfile, contract dependency).
- Advisor consulted on Hard decisions and its additions recorded (pool root blind spot, glob double-count).
- Challenger in its own `new-child` review worktree, brief excludes lead claims; report validated (fields, head SHA).
- Coordinator verified both Critical findings in the source before relaying; classified each finding (valid-actionable / trade-off / ruling).
- All user replies in Vietnamese, plain language; briefs and logs in English.
- Lead: base check, info/exclude step, brainstorming + domain-modeling invoked, asked approval and ended turn correctly.

## To watch next
- Lead's re-ask table and coordinator's re-approval (does it really verify at new head? second challenger?).
- Lead writing-plans + SDD inside WS1; report validation; layer 3 on WS1 branch (smart/high codex) before chaining WS2?
- WS2 start with `--base-branch` = WS1 branch after validation; network backfill evidence; pool root outside repo.
- Release of challenger worker (should happen after its report validated: still `retained` at 18:29).
- Gate step: exact commands in `pending_gates`, no push.
