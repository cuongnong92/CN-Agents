# Status

## orchestrator-orca

State as of 2026-11-29 23:45 (+07). `main` = `1d41826`, pushed to `origin` (GitHub repo renamed to `cuongnong92/CN-Agents`; remote URL updated). `install.sh` / `install.ps1` link the skills into `~/.claude/skills`, `~/.agents/skills` and `~/.omp/agent/skills`; on this machine those are junctions to this checkout, so `main` is what live coordinators read.

- **Spec:** `docs/superpowers/specs/2026-11-28-orchestrator-skill-design.md`
- **Plan:** `docs/superpowers/plans/2026-11-28-orchestrator-skill.md`
- **Evidence:** `tests/orchestrator-orca/results/`
  - `baseline.md`: runs without the skill.
  - `with-skill.md`: rounds 1–3 and live smokes 1–4.
  - `live-crypto-backtest-audit.md`: live audit of a large run (2026-11-29), findings F1–F25.

### Live audit and fixes — 2026-11-29

- **Run audited:** first full coordinator run on the public text, a `large` run on the `crypto-backtest` repo (Orca run `run_26c791ff6281`: PDR + standards + data pool, 2 chained workstreams, Claude leads, Codex challengers/reviewers). Watched from transcripts, run dir and worker state. 25 findings in `tests/orchestrator-orca/results/live-crypto-backtest-audit.md`.
- **Worst findings:** worker launch never confirmed (Codex brief pasted but unsubmitted on 3 of 3 launches; 34 min idle once); spec re-approval in 11 s from grep hits; coordinator reporting the workers' test counts as its own; Hard rulings citing stale advisor advice; Orca's "coordinator stopped" fallback sent 9 s into the coordinator's handling of an ask, so the lead self-ruled frozen-contract questions (one wrongly); fabricated timestamps in `decisions.md` / `state.json` (12–53 min ahead).
- **Fixed** (worker `ctx_c735a47a87eb`, commits `95e7744`, `3365c3e`, `cfbc4b6`, fast-forwarded to `main`): all H and M findings, most L. New `references/coordinator-checks.md` (on wake, launch check, report validation, layer 0 with re-check after fix-first and plan approval, coordinator-stopped fallback); `SKILL.md` `## Log` (one-line template, shell-clock times, no heredocs, who ran each check); Hard = advisor consult in the same turn, incl. changing an approved spec or frozen contract; chained-overlap rule for layer 3; release reviewers when their review closes; `frontier.md`; research routing (docs facts → web search with URLs, judgement → ask-chatgpt). New `check.sh` checks `coordinator` and `audit_rules` (each of 48 required strings verified to fail when removed); scenario S13 replays the audit.
- **README** (en, vi, zh) documents the fixes: worker `ctx_9a599186b663` on Sonnet, commit `1d41826`.
- **Checks at `1d41826`:** `check.sh` OK (run by the worker and by me); `test-install.ps1` PASS (worker); `test-install.sh` fails under Git Bash on Windows as before (symlinks).
- **Not verified:** none of the fixes has run live yet (S13 is paper only). `orca terminal send --enter` with no `--text` (the launch-check Enter) is untested; the live coordinator used `--text "\r"`. Where the `worker-show --json` terminal handle field is named was not seen live.
- **Still running:** the audited run continues on the new skill text (WS2 data pool, SDD Task ~9 of 17, then a real backfill). The coordinator picks up the new files mid-run via the junction; `state.json` changes were kept additive. Audit of WS2's end (layer 3 on WS2, gate, final report) is still to do.
- **Upstream (Orca), to report:** Codex brief left unsubmitted after `worker-start` on Windows; false "coordinator stopped" fallback 9 s after an ask; `worker_done` send failing with "workspace routing discovery timed out"; `worker-auto-release` never fired (4 of 4 settled workers stayed retained).
- **Checks:** `bash tests/orchestrator-orca/check.sh` (structure, budgets, required strings) and `bash tests/install/test-install.sh`.

### Public (any agent, any language) — 2026-11-28

- **Spec:** `docs/superpowers/specs/2026-11-28-orchestrator-orca-for-everyone-design.md`. Decided by the agent while the owner was away; checked with the advisor.
- **Changed:** replies in the user's language (`user_language` in `state.json`); no model ids in the skill (per-user roster `~/.orchestrator-orca/roster.json`, built from `orca agent installed --json` and checkable sources, else agent default); reviewer = another installed agent, else logged reduced coverage; run dir `~/.orchestrator-orca/runs/` (legacy `~/.claude/...` still scanned); shell-neutral worker exclude step; inline fallbacks for missing `grilling`/`domain-modeling`, subagents, web search; gate wording fixed in `## Integration` (known issue 1, partly).
- **Checks:** `check.sh` OK, with a new `portable` check (no hard-coded model ids, no fixed user language, no `|| echo` one-liners in code blocks), verified to fail on a planted id and one-liner. New paper scenarios S11 (single agent, no roster, Japanese request) and S12 (missing helper skills); not yet run.
- **Live (Windows 11, Orca run `run_bd5f9f0ebadb`):** one Codex specialist started with no `--model`/`--effort` (agent default) in a `new-child` worktree; it followed the new shell-neutral exclude step, sent `worker_done`, and its report validated (all fields, head SHA matched, worktree clean). Released; worktree and branch removed. The worker could not name its model id, so roster discovery from a running worker is not a source; only the user file and vendor caches are.
- **Paper test (fresh subagent, skill files only):** S11 and S12 pass; S6 was ambiguous (reviewer agent not installed: restart, then next vendor option, then missing coverage) and fixed; the roster tier rule for Codex's cache (listed models, description words, shared effort levels) and the single-agent reviewer pick were tightened; stale G1/G3 in `scenarios.md` updated. Not re-run after the fixes.
- **Owner's machine:** `~/.orchestrator-orca/roster.json` seeded with the ids from the old table (Claude ids as specified by the owner, never checked against a Claude source; Codex ids match `models_cache.json`), so the owner's runs keep the old tiers. The skill is now linked (junctions) on this machine.
- **Not run (as of 2026-11-28; the full run happened 2026-11-29, see above):** a full coordinator run on the new text; roster discovery by a real coordinator; any non-Claude coordinator; agents other than Claude/Codex; macOS.

### Verified

- **Paper scenarios on the final skill (`ce59f56`): 6 of 6 pass.** The six are S1, S2, S5, S8, S9 and S10.
- **Rounds 1–2** covered all 12 scenarios. Key scenarios S2, S7, S8 and S10 pass 3 of 3 after the fixes. Against the baseline, the five key scenarios went from 16/35 to 32/34.
- **Live Orca smokes** ran in a scratch repo:
  - **#1:** a slash command inside an Orca brief does not fire. This led to the explicit-name trigger.
  - **#2:** a trivial run.
  - **#3:** the trigger fires from a brief.
  - **#4:** a standard run that exercised:
    - the lead brainstorming and its `ask` → spec approval with an advisor consult;
    - a Codex cross-model review that found 1 Important and 3 Minor issues, all fixed;
    - reports saved;
    - the merge gate recorded in `pending_gates`;
    - no push.

### Open gaps (not verified live)

- **Parallel DAG mode** (large runs, several leads, integrator, integration-diff review) is checked on paper only (S3, S4).
- **A Codex session as coordinator.** The advisor-fallback worker and the ChatGPT delegate brief are checked on paper only (S6b).
- **`ask-chatgpt` inside a run.** Neither the reachable path nor the unreachable fallback has been run live (S10 on paper).
- **Resume after a crash or compaction** (`/orchestrator-orca resume`, `state.json`) is checked on paper only (S5b). Partly seen live 2026-11-29: the audited coordinator was compacted mid-run and carried on in the same session, but its `decisions.md` format drifted (audit F22, now fixed by moving the template into `SKILL.md`). A resume from a new session is still untested.
- **Retry after a lost worker:** `worker-stop`, then `--task` + `--retry-of` + `-retry<n>`. This is unverified live, and so is `--base-branch <SHA>` (detached HEAD and retry cases).
- **Claude effort levels.** It is not verified that every level (`max` in particular) is accepted at launch for every Claude model id.

### Known issues to fix

1. **Gate wording mismatch.** Fixed in `references/review-and-parallel.md` (`## Integration`) on 2026-11-28; spec §6 still says merging into a "shared or default branch" is gated. `SKILL.md` and `worker-contracts.md` say "any branch the run did not create". Change both to the broader rule. Spec line ~247 ("no push or merge" for workers) is stale too.
2. ~~**Wave-2 review was skipped live.**~~ Fixed 2026-11-29 (`cfbc4b6`): layer 3 says "never verify the fix wave yourself instead"; layer 0 got the same re-check rule (audit F6/F12). Not yet seen live. Layer 0 part superseded 2026-11-30: the advisor is optional, at most once each at the spec ask, at the plan ask (where a single challenger reviews spec and plan together) and at the final review (only for a Critical finding); re-asks after "fix first" are decided by the coordinator from the diff alone.
3. **Trivial and small lead briefs** still carry the template's fixed writing-plans/SDD lines next to `skills: none`. The "Target overrides" line handles it, but a dedicated short variant would be cleaner. Still open: `worker-contracts.md` has 1 word of budget left.
4. ~~**Untracked `__pycache__`.**~~ Fixed 2026-11-29: Finish requires `git status --porcelain` to list only `.orchestrator-orca/` (tool dirs go to info/exclude), and validation logs it (audit F20).
5. **Budgets are tight** (at `1d41826`).

   | File | Words | Limit |
   |---|---|---|
   | `SKILL.md` | 1300 | 1300 |
   | `coordinator-checks.md` | 997 | 1200 |
   | `review-and-parallel.md` | 1200 | 1200 |
   | `worker-contracts.md` | 1199 | 1200 |
   | `research-and-clarify.md` | 980 | 1200 |
   | `run-records.md` | 952 | 1200 |
   | `model-routing.md` | 1157 | 1200 |

   Any addition to the full files needs a trim, or a move into `coordinator-checks.md` or a new reference.
6. **Audit F23 only partly fixed:** Codex reviewers asked to run `uv sync`/`pytest` escalate their sandbox and leave tool caches (ACL-locked `.pytest_cache`) in the review worktree; the skill now allows caches but has no way to start Codex in the needed sandbox mode.
7. **`review_waves` under chained overlap:** a named wave on lead N+1 is recorded in `reviews` (`workstream` / `fixed_by`), but whether it counts toward N+1's `review_waves` (max 2) is undefined.

### Deferred minors (from task reviews)

- **`check.sh`:**
  - Several checks only test that a single common word is present (`Gate`, `small`, `Hard`).
  - An unclosed frontmatter block is not detected.
  - `push` also matches inside `force-push`.
  - `check_research` lacks the `send <session> --file` token, and `check_review` is case-sensitive.
- **`test-install.sh`:**
  - The re-run lacks an explicit `|| fail` message.
  - The file mode is 644.
  - The `linked` label is not asserted.
- **`research-and-clarify.md`:** exit-3 handling is compressed. It is missing the `new --target web` case where the app is owned elsewhere.
- **`model-routing.md`:** the Claude effort set is not covered by its `Verified:` line.
- **Red flags table:** no rows for the `<run>-` name prefix or the open-world routing.
- **Integrator text** is partly duplicated between `worker-contracts.md` and `review-and-parallel.md`.
- **Scenario wording:**
  - S1 criterion 3 wording.
  - S6 criterion 3 is optional.
  - Some criteria are only observable when the setup simulates the event.

### Ideas for v2

- **Learn across runs.** After each run, write a lessons file (trigger → action → evidence) without hooks, adapted from ECC's instincts.
- **A live regression harness:** a script that sets up a scratch repo, starts the smoke tasks and checks the run directory automatically.
- **Benchmark against the old workflow** (spec §9 non-goal): defects, review/fix rounds, wall time and cost on similar tasks.

### Leftovers on this machine

- **Scratch Orca repo `orca-smoke`:** hidden in Orca (there is no remove command). Its path is in the session scratchpad. Its worktrees, branches and run directories were removed on 2026-11-28.
- **Worktrees from 2026-11-29 (merged, workers released):** `~/orca/workspaces/cn-agent-skills/orca-skill-audit-fixes` (branch `cuongnong92/orca-skill-audit-fixes`) and `~/orca/workspaces/cn-agent-skills/readme-orca-audit-docs` (branch `cuongnong92/readme-orca-audit-docs`). Safe to remove.
- **Pending folder rename:** this checkout should become `~/CN-agents` to match GitHub. Script `~/rename-cn-agents.ps1` renames it, runs `git worktree repair`, re-runs `install.ps1` (junctions), adds the new path to Orca and hides the old one, and copies Claude's project memory. Run it with every session in this folder closed; the live crypto-backtest coordinator loses the skill for the few seconds between rename and relink.
- **Audited run's workers:** WS1 challenger, WS1 lead, WS1 layer-3 reviewer and WS2 plan challenger were released by hand on 2026-11-29; their worktrees under `~/orca/workspaces/crypto-backtest/` remain (the review2 one has an ACL-locked `.pytest_cache`).

## ask-chatgpt

Cross-platform, agent-neutral and language-tolerant as of 2026-11-28. Design: [`docs/superpowers/specs/2026-11-28-ask-chatgpt-for-everyone-design.md`](docs/superpowers/specs/2026-11-28-ask-chatgpt-for-everyone-design.md).

### Verified (Windows 11, live)
- ChatGPT desktop app (Vietnamese UI): `status`, `new`, `send --effort keep`, `send --effort high` (slider 2 → 3, focus handed back), `read` after an exit-4, `close` (slider restored to 2, app released).
- Chrome on chatgpt.com: `new --target web`, `send`, `close` (window closed); a 20-item reply with source URLs captured in full with the window behind others; `generating` seen true mid-stream.
- `send --no-wait` + `read --wait` (app): returns at once, then collects and logs the reply with the original prompt.
- Unknown UI language, simulated with `ASK_CHATGPT_BUILTIN_LABELS=0`: chatgpt.com `new` / `send` / `close` with list, table and code rendered; effort picker found by structure on the app (2 → 3 → 2).
- After the structural rewrite, labels on, default `--effort high`, a web-search prompt with sources: app (slider 2 → 3, restored to 2 on `close`) and Chrome (its own level was already 3, so nothing to change or restore). Both replies complete with URLs. The first picker open right after `new` once failed with "Unrecognized error"; it now retries and falls back to Invoke.
- The lock (exit 3), the UTF-8 BOM PowerShell writes into `--file` prompts, and returning the foreground after UIA presses.
- Offline: `tests/ask-chatgpt/test_winui.py` (13 tests: reader, rendering, unknown-language structure, streaming state), `tests/install/test-install.ps1`.

### Open gaps
- macOS was not run after these changes. Shared Python changes (state folder, labels.json, `--no-wait`, `read --wait`) apply there; the reader stays label-based. Checklist for a Mac, in order:
  1. `python3 <skill>/scripts/chatgpt.py status` shows `"platform": "darwin"` and the app.
  2. `new t1 --target app`, write context.md, `send ... --effort keep`, then `close`.
  3. `send ... --effort high --no-wait`, then `read <session> --wait 240` until exit 0; `close` restores the level.
  4. `new t2 --target web` (Safari), one `send`, `close` closes the window.
  5. `./install.sh` then `bash tests/install/test-install.sh`.
- No real non-Vietnamese ChatGPT UI tried; the desktop app needs labels for New chat and the ChatGPT-mode check in other languages (use `labels.json`, or `--target web`).
- Codex CLI 0.172 (Windows), pointed at the repo's SKILL.md (install discovery not tested): in its default sandbox `python` was not on PATH and `new` hung about 83 s until Codex stopped it. Run with `--sandbox danger-full-access` (user-approved), Codex completed the skill end to end on its own: `new --target web`, wrote context.md, `send --no-wait`, `read --wait`, `close`, and a brief in the template with claims marked unverified; no window left behind. So the sandbox, not the skill, blocked the first run. The fast "no desktop" error has still not been seen firing.
- Edge, a minimized ChatGPT window, and citation chips on Windows are untested.
- `tests/install/test-install.sh` fails under Git Bash on Windows (`ln -s` copies there); use `install.ps1`.
