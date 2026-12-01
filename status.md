# Status

State as of 2026-12-01. GitHub repo: `cuongnong92/CN-Agents`. `install.ps1` / `install.sh` link every skill in `skills/` into `~/.claude/skills`, `~/.agents/skills` and `~/.omp/agent/skills`; on this machine those are junctions to this checkout, so `main` is what live sessions read.

Layer-3 rule in all three orchestrator skills (2026-12-01): one cross-model review per branch, at most 1 fix wave; the coordinator checks the fix diff against each sent finding, no fresh re-review; anything still open is an accepted risk.

## orchestrator-claude and orchestrator-codex

Native coordinators without Orca, merged 2026-12-01 (`660b273`). Spec `docs/superpowers/specs/2026-11-30-native-orchestrators-design.md`, plan `docs/superpowers/plans/2026-11-30-native-orchestrators.md`, evidence `tests/orchestrator-{claude,codex}/results/`. Run log: `~/.orchestrator-orca/runs/cn-agent-skills/20261130-0016-claude-codex-native-orchestrators/decisions.md`.

Checks: `bash tests/orchestrator-claude/check.sh`, `bash tests/orchestrator-codex/check.sh`; `mutation.sh` in the same folders only when a pinned string is added or changed (slow).

### Unfixed findings (from the last cross-model review, logged as accepted risks)

1. **R1, Critical: attempt written after dispatch.** The workstream's attempt number reaches `state.json` only after the follow-up is sent; a coordinator interrupted in between can accept an old ASK/DONE for the new attempt. Fix: write the new attempt to `state.json` before sending.
2. **R2: pause checked only on resume.** Within a live session the coordinator can still reply to or restart a paused worker. Fix: check `pause` on every wake and before every send.
3. **R3: reply-only helpers' attempt not stored.** Helpers without a worktree have no recorded attempt to validate against.
4. **R4 (codex): saved ASK and answer lost on the Restart path.** A restart in a new worktree drops the pending ASK and its reply.
5. **R5: managed hooks still run** under `claude -p --safe-mode` (admin policy and managed plugins). Disclosed in the skill; user-level hook suppression is unverified.
6. **R6: a late fix in a chained workstream can be reverted** by a later commit; only the final range is re-read.
7. **R7: plain `git worktree remove` deletes ignored draft files.**
8. **R8: scenario exceptions (EXC-1).** X2, X3, X11, C3, C8, C11 recorded FAIL when scored as written (also X11 run 3, X3 run 3, C3 run 2 red). Mostly the blind runner skipping steps or criteria stricter than the skill.
9. **R9 (codex): launch record not restated** at the preflight and resume recipes (exec session id / thread id).

R1–R4 and R9 are gaps in the instructions; fix them before relying on either skill.

### Not verified

- Neither skill has run live as coordinator.
- Codex: writer workers through escalated `codex exec`, escalated `claude -p` from Codex, `--safe-mode` suppressing user hooks.
- macOS.

## orchestrator-orca

Coordinator on Orca workers. Evidence `tests/orchestrator-orca/results/` (`live-crypto-backtest-audit.md`: findings F1–F25, fixed 2026-11-29). Check: `bash tests/orchestrator-orca/check.sh`.

### Known issues

1. **Spec gate wording:** `docs/superpowers/specs/2026-11-28-orchestrator-skill-design.md` §6 still gates only merges into a "shared or default branch"; the skill gates any branch the run did not create.
2. **Trivial and small lead briefs** still carry the template's writing-plans/SDD lines next to `skills: none`; a short variant would be cleaner.
3. **Word budgets are tight** (`SKILL.md` and `review-and-parallel.md` at their limit); additions need a trim.
4. **Audit F23 partly open:** Codex reviewers that run `uv sync`/`pytest` escalate and leave ACL-locked caches; no way to start Codex in the needed sandbox mode.
5. **`review_waves` under chained overlap:** whether a named wave on lead N+1 counts toward N+1's cap (now 1) is undefined.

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
