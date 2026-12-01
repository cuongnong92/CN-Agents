# orchestrator-orca for everyone: design

> **Historical record (2026-11-28).** The live rules are in `skills/orchestrator-orca/`; where this spec differs, the skill wins. Main change since: a missing or failing outside agent is no longer replaced by a same-vendor review; layers 0, 3 and 4 are skipped and logged `outside review: skipped (<reason>)`.

Date: 2026-11-28. Status: decided by the agent (the owner delegated every decision and is away); hard calls checked with the advisor.

## Intent

Make `orchestrator-orca` usable by anyone who has Orca, from whichever coding agent they run as coordinator (Claude Code, Codex, Cursor, Antigravity, OpenCode, ...), on Windows or macOS, talking to them in their own language, with whatever agents and models they have installed. Same move as `ask-chatgpt` (spec `2026-11-28-ask-chatgpt-for-everyone-design.md`).

## What tied it to the owner's setup

- User replies hard-coded to Vietnamese (SKILL.md language line, steps 1/5/8, run-records resume).
- `model-routing.md` pins the owner's exact model ids (`claude-fable-5-2`, `gpt-6.2-astra`, ...) and assumes both Claude and Codex are installed.
- Cross-model review assumes "the other vendor" is always Claude or Codex.
- Run records live in `~/.claude/orchestrator-orca/`.
- The worker Shared block uses a bash-only `grep ... || echo` line; a Windows worker in PowerShell cannot run it.
- `check.sh` requires the owner's model ids and the word "Vietnamese".

## Goals

- Coordinator can be any agent that can run shell commands and write files; nothing assumes Claude Code tools beyond what already has a fallback (advisor).
- Workers use the agents Orca reports as installed (`orca agent installed --json`), with any mix: one agent only, two vendors, more.
- Models and efforts come from a per-user roster file, never from ids baked into the skill.
- User-facing replies in the user's language; briefs, logs and worker messages stay English (one shared working language for heterogeneous workers; `check_english` keeps the skill files diacritic-free).
- Windows and macOS: no POSIX-only command in anything a worker or the coordinator must run.

## Non-goals

- Supporting non-Orca orchestration (plain subagents, tmux). Orca stays the hard dependency.
- Re-verifying every agent/model combination live; only Claude + Codex on Windows can be smoke-checked here.
- Changing the run flow, gate, decision classes or review layers.

## Anti-goals

- Guessing a model id and starting a worker on something the user's account cannot run, or silently on the wrong tier.
- Calling a same-vendor review "cross-model" without saying so.

## Approaches considered

1. **Keep a built-in id table, extend it per vendor.** Simple, but stale within weeks and wrong for every account with a different plan.
2. **Roster file plus discovery (chosen).** At start the coordinator reads `~/.orchestrator-orca/roster.json` (agent -> tier -> model id and supported efforts). If missing or missing an installed agent, it builds entries from `orca agent installed --json` plus a model cache the agent ships (e.g. Codex's `models_cache.json`), writes the file, and logs it. Unknown ids: start that agent without `--model/--effort` (its own configured default), log `model: agent default` as a Taste decision. Example rows stay in the reference as illustration, clearly dated.
3. **Ask the user for models on first run.** Blocks unattended runs; rejected (the gate is only for shared-state actions).

## Decisions

- **Language:** "Reply to the user in the language they write in; briefs, logs and worker messages in English."
- **Roster:** `references/model-routing.md` rewritten around tiers and roles (unchanged) plus a `## Roster` section: file path, JSON shape, discovery order, the agent-default fallback, and a dated example. Standing order 2 becomes: every `worker-start` carries `--model` and `--effort` when the roster has a verified id for that agent; otherwise omit both and log it.
- **Vendor choice:** leads default to the coordinator's own agent if installed, else the user's Orca default (`default: true`). Cross-model reviewer: a different agent than the lead when one is installed; with only one agent, a different model of the same agent (another tier or family) and log `cross-model review: same vendor (reduced coverage)`. Never unlogged.
- **Run dir:** `~/.orchestrator-orca/runs/...`; resume also scans the legacy `~/.claude/orchestrator-orca/runs/...`. On Windows `~` is `%USERPROFILE%`; pass absolute paths.
- **Shell-neutral worker rules:** the report-exclude line becomes an instruction ("add `.orchestrator-orca/` as a line in `<git rev-parse --git-common-dir>/info/exclude` if it is not there") rather than a bash one-liner; multiline text always via the file-writing tool.
- **Prerequisites stated:** Orca with the `orchestration` skill; superpowers skills (brainstorming, writing-plans, subagent-driven-development) and `grilling`/`domain-modeling` for workers and coordinator; `ask-chatgpt` optional. README section lists them and how to install for non-Claude agents.
- **Tests:** `check.sh` drops the owner's ids and "Vietnamese"; adds checks for the roster section, `orca agent installed`, user-language rule, legacy run-dir scan, and absence of hard-coded model ids in SKILL.md.

## Advisor corrections (folded in)

- Roster ids only from a checkable source: the user's roster file or a vendor cache the agent ships (e.g. Codex `models_cache.json`). A start that succeeded is not one (ids are opaque; the receipt says `ready` before the agent launches). Never from the coordinator's memory of a model family. Otherwise: agent default.
- Per-agent capability flags in the roster (`model`, `effort` support); per `worker-start --help`, OpenCode takes no effort and needs an existing worktree for `--model` (so none with `new-child`), zcode ignores `--model`.
- "Always `--model --effort`" is relaxed everywhere it appears: SKILL.md standing order, step 4 template, red flags; DAG step 4; retry command; `check.sh`. Escalation on an agent-default worker: "one tier up" = switch to an agent with a roster id one tier up, else raise effort if supported, else go straight to `failed`/Hard.
- Single agent and no second roster model: reviewer is a fresh worker on the same agent/model, logged `cross-model review: same model, fresh context (reduced coverage)`. The "never silently replaced" rule now reads "never unlogged". A reviewer `UNAVAILABLE` while another agent is installed is still missing coverage.
- `grilling` and `domain-modeling` come from the public `mattpocock/skills` repo; superpowers from `obra/superpowers`. Listed as prerequisites in the README, with an inline fallback in the skill when absent (self-grill in numbered rounds with recommended answers; glossary/ADR drafts by hand). A lead missing a named superpowers skill asks the coordinator instead of improvising.
- Coordinator tools that not every agent has (read-only subagents, WebSearch): fall back to a specialist worker.
- `state.json` gains `user_language`, set at step 1, used for gate re-asks and the report after resume.
- Verification: `check.sh`, plus one live trivial smoke with no roster file (discovery + worker on agent default) if Orca allows; `status.md` records what was and was not run.

## Left to the builder

- Exact wording and trims to keep within the word budgets (SKILL.md 1300, references 1200).
- Exact roster JSON field names (documented in `model-routing.md`).
