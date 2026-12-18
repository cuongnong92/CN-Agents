# Status

State as of 2026-12-01. GitHub repo: `cuongnong92/CN-Agents`. `install.ps1` / `install.sh` link every skill in `skills/` into `~/.claude/skills`, `~/.agents/skills` and `~/.omp/agent/skills`; on this machine those are junctions to this checkout, so `main` is what live sessions read.

Layer-3 rule in all three orchestrator skills (2026-12-01): one cross-model review per branch, at most 1 fix wave; the coordinator checks the fix diff against each sent finding, no fresh re-review; anything still open is an accepted risk. A chained named wave counts toward the reviewed workstream's `review_waves`.

One cross-review rule in all three (2026-12-02): layer 3 is the only outside-vendor review. Layer 0 (spec ask, plan ask) is the coordinator's own check, with no challenger; layer 4 is gone, its risk lenses (security, data-migration, API contract) go into the one layer-3 reviewer's `{{in_scope}}`. Evidence: the VPS agent run `20261202-0127-opposite-entry-hedge-limits` ran four outside reviews on a chained pair (a plan challenger and a layer-3 reviewer per workstream) plus a separate data-migration lens. Recorded results in `tests/orchestrator-*/results/` predate this rule.

Brainstorming rule in all three (2026-12-01): a lead runs `superpowers:brainstorming` at most once, only to write a standard workstream's first spec. Trivial and small leads, review waves, fixups, restarts, retries and fixes inside an approved spec do not run it; the lead picks its own approach, and the Lead brief says this overrides using-superpowers. Evidence: Orca sessions from 2026-11-20 to 11-27 with no orchestrator run dir (Fin-30/Fin-309, cash-analytics) ran brainstorming in every lead, including three relaunches of an already-decided Fin-309 task. Leads dispatched by orchestrator-orca ran it only when authoring a spec, because the coordinator wrote "Do not run brainstorming" into restart briefs by hand.

Visual-companion rule in all three (2026-12-18): when a lead runs `superpowers:brainstorming`, the Lead brief tells it the visual companion is already declined (no offer, no browser mockups; stay in text). The ASK rule in each `coordinator-checks.md` makes the coordinator decline it if a lead offers it. Reason: the companion's throwaway mockups polluted the design of frontend and UI/UX tasks. `check.sh` pins both strings.

## orchestrator-claude and orchestrator-codex

Native coordinators without Orca, merged 2026-12-01 (`660b273`). Spec `docs/superpowers/specs/2026-11-30-native-orchestrators-design.md`, plan `docs/superpowers/plans/2026-11-30-native-orchestrators.md`, evidence `tests/orchestrator-{claude,codex}/results/`. Run log: `~/.orchestrator-orca/runs/cn-agent-skills/20261130-0016-claude-codex-native-orchestrators/decisions.md`.

Checks: `bash tests/orchestrator-claude/check.sh`, `bash tests/orchestrator-codex/check.sh`; `mutation.sh` in the same folders only when a pinned string is added or changed (slow).

### Cross-model review findings

Fixed in the instructions on 2026-12-01 (wording only, checked by `check.sh`; not re-run in blind scenarios or live):

- **R1:** the new `attempt` is written to `state.json` before the launch or message is sent (`run-records.md` field note; reply recipe in `native-mechanics.md`).
- **R2:** `pause` is checked on every wake and before every send (`## On wake`; reply recipe).
- **R3:** `reviews` entries carry `attempt`, covering reply-only helpers.
- **R4:** the Restart block carries any open ASK with its answer; codex `## Resume` restarts an unresumable saved ASK with it.
- **R6:** before the gate, each accepted fix is checked with `--is-ancestor` and its file:line re-read at the result tip; a reverted fix goes back as a wave.
- **R7:** cleanup archives ignored non-cache files (`status --porcelain --ignored`) before `git worktree remove`.
- **R9 (codex):** the launch record is restated at preflight item 5 and at the `exec resume` recipe.

Still open:

- **R5:** managed hooks still run under `claude -p --safe-mode` (admin policy and managed plugins). Disclosed as an accepted risk; user-level hook suppression is unverified.
- **R8:** scenario exceptions (EXC-1). X2, X3, X11, C3, C8, C11 recorded FAIL when scored as written (also X11 run 3, X3 run 3, C3 run 2 red). These are mostly the blind runner skipping steps or criteria stricter than the skill. The evidence in `tests/*/results/` predates the 2026-12-01 edits.

### Not verified

- Neither skill has run live as coordinator.
- Codex: writer workers through escalated `codex exec`, escalated `claude -p` from Codex, `--safe-mode` suppressing user hooks.
- macOS.

## orchestrator-orca

Coordinator on Orca workers. Its 2026-11-28 design spec and plan were removed on 2026-12-01 as outdated; the skill files are the source of truth (history in git). Evidence `tests/orchestrator-orca/results/` (`live-crypto-backtest-audit.md`: findings F1–F25, fixed 2026-11-29). Check: `bash tests/orchestrator-orca/check.sh`.

### Known issues

1. **Word budgets are tight:** every `SKILL.md` and reference in the three skills sits within a few words of its `check.sh` cap, so additions need a trim.
2. **Audit F23 partly open:** Codex reviewers that run `uv sync`/`pytest` escalate and leave ACL-locked caches; no way to start Codex in the needed sandbox mode.

Fixed 2026-12-01: trivial and small lead briefs (the writing-plans/SDD lines now apply only "If listed"); `review_waves` under chained overlap (a named wave counts toward the reviewed workstream N).

### Not verified live

- Parallel DAG mode (several leads, integrator, integration-diff review): paper only (S3, S4).
- A Codex session as coordinator; `ask-chatgpt` inside a run.
- Resume from a new session; retry after a lost worker (`--task` + `--retry-of`, `--base-branch <SHA>`); reopen-in-place of a lost worker (S14, paper only).
- Every Claude effort level at launch.

### Upstream (Orca), to report

- Codex brief left unsubmitted after `worker-start` on Windows; briefs to Codex workers sometimes never delivered.
- False "coordinator stopped" fallback seconds after an ask.
- Orca restart loses running workers and pending escalations.
- `worker_done` send failing with "workspace routing discovery timed out"; `worker-auto-release` never fired.

### Deferred minors

- `check.sh`: some checks test one common word (`Gate`, `small`, `Hard`); unclosed frontmatter not detected; `push` matches inside `force-push`.
- `test-install.sh` fails under Git Bash on Windows (symlinks become copies); use `install.ps1`.

## ask-chatgpt

Cross-platform, agent-neutral. Spec `docs/superpowers/specs/2026-11-28-ask-chatgpt-for-everyone-design.md`. Verified live on Windows 11 (desktop app and Chrome on chatgpt.com, `--no-wait` + `read --wait`, unknown UI language via structure); offline tests `tests/ask-chatgpt/test_winui.py`.

### Open gaps

- macOS not run since the cross-platform changes. Checklist: `status` shows `darwin`; `new --target app` / `send --effort keep` / `close`; `send --effort high --no-wait` then `read --wait 240`, `close` restores the level; `new --target web` (Safari) / `send` / `close`; `./install.sh` then `bash tests/install/test-install.sh`.
- No real non-Vietnamese ChatGPT UI tried (desktop app needs labels; use `labels.json` or `--target web`).
- Codex default sandbox has no `python` on PATH; it works with `--sandbox danger-full-access`.
- Edge, a minimized ChatGPT window, and citation chips on Windows untested.

## Leftovers on this machine

- **Pending folder rename:** this checkout should become `~/CN-Agents` to match GitHub. Close every session in this folder, then run `powershell -ExecutionPolicy Bypass -File ~/rename-cn-agents.ps1` (renames, `git worktree repair`, re-runs `install.ps1`, re-registers the path in Orca, copies Claude's project memory).
- **Branch `cuongnong92/claude-codex-native-orchestrators-native-orchestrators-review1`** (`903aab5`, not merged): an accidental commit from a reviewer brief; safe to delete with `git branch -D`.
- **crypto-backtest worktrees** under `~/orca/workspaces/crypto-backtest/` from the 2026-11-29 audit (one has an ACL-locked `.pytest_cache`).
- **Scratch Orca repo `orca-smoke`:** hidden in Orca (no remove command).
