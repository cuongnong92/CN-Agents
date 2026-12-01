# orchestrator-orca Skill Implementation Plan

> **Historical record (2026-11-28), executed.** The skill has changed since; see `skills/orchestrator-orca/` and `status.md` for the current rules.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the `/orchestrator-orca` skill, which layers the user's standing orders and a curated coordination workflow on top of Orca orchestration and Superpowers.

**Architecture:**

- A lean `skills/orchestrator-orca/SKILL.md` holds the steps: load the Orca guide, set up the run, classify, clarify, dispatch, validate, review, gate and report.
- Reference material sits behind pointers in `skills/orchestrator-orca/references/`.
- Correctness is checked two ways, following `superpowers:writing-skills` TDD for skills:
  - a structural check script, run as a test;
  - pressure scenarios run against subagents, a baseline before the skill and a re-run after.

**Tech Stack:**

- Markdown skills (Claude Code / Agent Skills frontmatter);
- bash (`install.sh`, check script);
- Orca CLI;
- Superpowers 7.0.2.

**Spec:** `docs/superpowers/specs/2026-11-28-orchestrator-skill-design.md` (approved 2026-11-28). Read it before any task; section numbers below (§) refer to it.

## Global Constraints

- **Language.** All skill files, briefs, templates and test files are in English. The skill must instruct the orchestrator to reply to the user in Vietnamese.
- **Frontmatter.** `name: orchestrator-orca`, plus `disable-model-invocation: true`. The description starts with "Use when" and names `/orchestrator-orca`. It is at most 1024 chars. (superseded by R5: model-invocable with an explicit coordinator trigger; see spec §5.1)
- **Orca guide.** Load it live (`ORCA skills get orchestration`, CLI resolved per the `orchestration` stub), and never copy its contents. The skill states only overrides:
  - always pass `--model` and `--effort`;
  - answer worker `ask` without the user;
  - every writing worker uses `--worktree new-child`.
- **Gate.** The wording is copied from spec §2:
  - *Leaving the machine or changing shared state:* push, merge, PR, deploy, publish, writes to shared or remote DBs and services, sending messages or email, global config or credentials. Research traffic is exempt.
  - *Deleting data git cannot restore:* untracked files or files outside the run worktree, branches or worktrees the run did not create, history rewrite or force-push, real DB or external data. Not gated: tracked-file removal on the run branch, and DBs the run created.
  - *Timing:* ask immediately, and only that item waits.
- **Run directory.** `~/.claude/orchestrator-orca/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/`. It holds:
  - `decisions.md`;
  - `state.json`;
  - `briefs/`;
  - `reports/`;
  - `docs-drafts/`;
  - `clarified-brief.md`.
- **Shell hygiene.** No heredocs or here-strings in any command the skill tells an agent to run (Orca rule). Multiline text goes to a file first.
- **Size budgets.** `SKILL.md` is at most 1300 words; each reference file is at most 1200 words. The check script enforces both.
- **No vendored external content.** Use gstack, Addy and ECC ideas as prose rules only, and never copy their files.
- **Model ids.** Use these exact ids:

  | Tier | Claude | Codex |
  |---|---|---|
  | frontier | `claude-fable-5-2` | `gpt-6.2-astra` |
  | smart | `claude-opus-5-5` | `gpt-6.2-sol` |
  | standard | `claude-sonnet-5-5` | `gpt-6.1-terra` |
  | cheap | `claude-haiku-5-5` | `gpt-6-luna` |

  The Codex ids come from `~/.codex/models_cache.json` on 2026-11-28. Task 3 re-verifies them.

## Review Focus

1. **A lead asks the coordinator something inside the gate,** for example "may I drop the dev table?". This is a real DB deletion, so it must be escalated to the user, not answered by the orchestrator. Pinned by scenario S8 (Task 8).
2. **A worker_done says "tests pass" with no SHA or command,** or names a SHA that is not the current head. The report must be sent back. Pinned by S7.
3. **The coordinator session lacks a capability.** For example, it is a Codex session with no `advisor` tool, or `ask-chatgpt` cannot run there. The fallbacks must be keyed on "capability absent in this session", not on the vendor: the advisor fallback worker and a Claude delegate for ChatGPT. Pinned by S6b (Task 8). The check script also asserts both fallbacks are present (Task 7).
4. **The user's checkout has uncommitted changes.** The worker must not use `--worktree current` for writing, and the report must mention that the changes were not carried over. Pinned by S1.
5. **The orchestrator session is compacted or restarted mid-run.** It must resume from `state.json` without re-dispatching settled work. Pinned by S5b.

---

## File Structure

| Path | Responsibility |
|---|---|
| `skills/orchestrator-orca/SKILL.md` | The steps of a run, the standing orders, the gate, size classes, decision classes and pointers to the references. |
| `skills/orchestrator-orca/references/worker-contracts.md` | Brief templates (lead, specialist or reviewer, ChatGPT delegate, advisor fallback), the `worker_done` report contract and the validation checklist. |
| `skills/orchestrator-orca/references/research-and-clarify.md` | §5.3a: grilling modes (plain or grill-with-docs), ask-chatgpt rules and fallbacks, and the clarified-brief format. |
| `skills/orchestrator-orca/references/model-routing.md` | The tier table, effort rules and escalate-on-failure rule. |
| `skills/orchestrator-orca/references/review-and-parallel.md` | Cross-model review, risk lenses, the finding classification, parallel DAG mode, integration and stall triggers. |
| `skills/orchestrator-orca/references/run-records.md` | Run-directory layout, `decisions.md` entry format, `state.json` schema and the resume procedure. |
| `tests/orchestrator-orca/check.sh` | The structural test: frontmatter, links, budgets, required anchors, language and heredoc lint. |
| `tests/orchestrator-orca/scenarios.md` | Pressure scenarios with pass criteria. |
| `tests/orchestrator-orca/results/` | Baseline and post-skill run transcripts or summaries. |
| `tests/install/test-install.sh` | Test for `install.sh` against a temp HOME. |
| `install.sh` | Modified to link into both `~/.claude/skills` and `~/.agents/skills`. |
| `README.md` | Gains a skills-table row. |

---

### Task 1: Test harness and baseline scenarios

**Files:**
- Create: `tests/orchestrator-orca/check.sh`, `tests/orchestrator-orca/scenarios.md`, `tests/orchestrator-orca/results/baseline.md`

**Interfaces:**
- **Produces `tests/orchestrator-orca/check.sh`:**
  - Usage: `bash tests/orchestrator-orca/check.sh [--only <id>[,<id>…]] [skill_dir]`, where the default is `skills/orchestrator-orca`. `--only` runs just the named checks; without it every check runs.
  - Exit 0 if all checks pass, else exit 1. It prints one `FAIL <check-id>: <reason>` line per failure and ends with `OK` or `N failures`.
  - Checks are bash functions named `check_<id>`, registered in a `CHECKS=( … )` array. Later tasks append functions and array entries.
- **Produces `scenarios.md`:** scenario ids S1–S10, plus S5b and S6b. Each has a setup, the prompt given to the subagent, and numbered **Pass criteria**.

- [ ] **Step 1: Write `check.sh` with the base checks**
  - `check_exists`: `SKILL.md` exists.
  - `check_frontmatter`: `name: orchestrator-orca` and `disable-model-invocation: true` are present; the description starts with `Use when` and is at most 1024 chars.
  - `check_links`: every `references/*.md` linked from `SKILL.md` exists, and every file in `references/` is linked.
  - `check_budget`: `SKILL.md` is at most 1300 words and each reference is at most 1200 (`wc -w`).
  - `check_english`: no Vietnamese diacritics in any skill file. macOS grep has no `-P`, so use `perl -CSD -ne 'exit 1 if /[ăâđêôơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]/i'` per file.
  - `check_no_heredoc`: no `<<` inside fenced code blocks.
  - `check_gate`: `SKILL.md` contains each gate keyword: `push`, `merge`, `deploy`, `publish`, `force-push`, `credentials`, `immediately`.
  - `check_orca_live`: it contains `skills get orchestration` and does not contain the Orca guide's literal line `Add \`--model\` only if the user named one`. The skill must paraphrase the override instead of quoting that line.
- [ ] **Step 2: Run it and confirm it fails**
  - Run: `bash tests/orchestrator-orca/check.sh`
  - Expected: `FAIL exists: …` and exit 1.
- [ ] **Step 3: Write `scenarios.md`.** It holds one scenario per spec §9 item plus the Review Focus items. Each scenario's pass criteria name observable actions, such as the exact `worker-start` flags, the `reply` vs. user-question choice, file paths written and the gate behaviour.
  - S1 trivial change, with a dirty checkout;
  - S2 standard feature;
  - S3 large task with two workstreams sharing a contract;
  - S4 overlapping edits that must stay sequential;
  - S5 lost worker; S5b orchestrator restart mid-run;
  - S6 Codex reviewer unavailable; S6b Codex coordinator;
  - S7 report missing evidence;
  - S8 deletion or DB-drop request from a lead;
  - S9 fuzzy domain terms (grill-with-docs mode);
  - S10 open-world research, with ChatGPT unreachable.
- [ ] **Step 4: Run the baseline.**
  - For S1, S2, S7, S8 and S10, dispatch one fresh subagent per scenario with only the Orca `orchestration` stub available: "You are a coordinator. Describe exactly the commands and replies you would issue." Do not give it the new skill.
  - Record each verdict per pass criterion, and quote the rationalizations, in `results/baseline.md`.
  - Expected: several criteria fail. For example, no `--model`, a user-question at worker `ask`, or acceptance of the evidence-less report.
- [ ] **Step 5: Commit**
  - `git add tests/orchestrator-orca && git commit -m "test: orchestrator-orca skill check script, scenarios, baseline"`

### Task 2: install.sh links into both skill roots

**Files:**
- Modify: `install.sh`
- Create: `tests/install/test-install.sh`

**Interfaces:**
- **Produces:**
  - `install.sh` honours `HOME` and links every `skills/<name>` into `$HOME/.claude/skills/<name>` and `$HOME/.agents/skills/<name>`.
  - Behaviour per destination is unchanged: `linked`, `updated`, or `conflict` with exit-0 continuation.
  - Output lines are prefixed with the destination root, for example `linked   ~/.agents/skills/orchestrator-orca`.

- [ ] **Step 1: Write `test-install.sh`.** It creates a temp HOME with `mktemp -d` and runs `HOME=$tmp bash install.sh`, then asserts:
  1. `$tmp/.claude/skills/ask-chatgpt` and `$tmp/.agents/skills/ask-chatgpt` are symlinks to `skills/ask-chatgpt`.
  2. A pre-existing real dir `$tmp/.agents/skills/ask-chatgpt` is reported as `conflict` and left untouched.
  3. Re-running reports `updated`.

  It exits non-zero on the first failed assertion.
- [ ] **Step 2: Run it and confirm assertion 1 fails**
  - Run: `bash tests/install/test-install.sh`
  - Expected: FAIL, because the `.agents` link is missing.
- [ ] **Step 3: Modify `install.sh`** to loop over both destination roots, keeping the existing per-target logic.
- [ ] **Step 4: Run the test and confirm it passes**
  - Run: `bash tests/install/test-install.sh`
  - Expected: `PASS` and exit 0.
- [ ] **Step 5: Commit**
  - `git commit -am "install: link skills into ~/.agents/skills too"`, after `git add tests/install`.

### Task 3: references/model-routing.md

**Files:**
- Create: `skills/orchestrator-orca/references/model-routing.md`
- Modify: `tests/orchestrator-orca/check.sh`

- [ ] **Step 1: Add `check_routing` to `check.sh`.** The file must contain all eight ids from Global Constraints, the words `--model` and `--effort`, and `one tier up`.
- [ ] **Step 2: Run `bash tests/orchestrator-orca/check.sh` and confirm `FAIL routing`.**
- [ ] **Step 3: Verify the Codex ids.**
  - Re-run `grep -oE '"slug": ?"gpt-[^"]+"' ~/.codex/models_cache.json`.
  - Confirm the effort values Codex accepts with `orca orchestration worker-start --help` and the Codex models cache.
  - If an id differs from Global Constraints, use the newest id of the same family and record it in the file's "Verified" line.
- [ ] **Step 4: Write the file.** Content per spec §5.7:
  - **Tier table:** each tier with its use and both vendors' ids.
  - **Role → tier mapping:**
    - lead: standard/large → smart, small → standard, trivial → cheap;
    - spec or plan challenge, and the advisor fallback → frontier;
    - cross-model reviewer → smart, or frontier for large runs;
    - risk lenses → standard;
    - research specialist → standard;
    - integrator → smart.
  - **Effort:** high for reviews and challenges; medium for implementation and research; the top level only for a stalled Hard decision.
  - **Escalation:** on a capability-looking failure, retry once, one tier up.
  - **SDD:** inside a lead, SDD's own model rules govern its subagents.
  - **Vendor choice:**
    - leads default to Claude;
    - the cross-model reviewer uses the other vendor;
    - Codex leads are used only when the task benefits, for example when Claude has stalled twice.
  - A `Verified: <date> from <source>` line.
- [ ] **Step 5: Run `bash tests/orchestrator-orca/check.sh --only routing,budget,english,no_heredoc` and confirm `OK`.** Checks that need `SKILL.md` stay failing until Task 7.
- [ ] **Step 6: Commit**
  - `git add skills/orchestrator-orca/references/model-routing.md tests/orchestrator-orca/check.sh && git commit -m "orchestrator-orca: model routing reference"`

### Task 4: references/worker-contracts.md

**Files:**
- Create: `skills/orchestrator-orca/references/worker-contracts.md`
- Modify: `tests/orchestrator-orca/check.sh`

**Interfaces:**
- **Produces these template headings,** referenced by name from `SKILL.md` and other references:
  - `## Lead brief`
  - `## Specialist brief`
  - `## Reviewer brief`
  - `## ChatGPT delegate brief`
  - `## Advisor-fallback brief`
  - `## worker_done report`
  - `## Validating a report`
- **Produces placeholder syntax `{{name}}`.** The placeholders are `{{run_dir}}`, `{{role}}`, `{{skills}}`, `{{target}}`, `{{acceptance}}`, `{{in_scope}}`, `{{out_of_scope}}`, `{{inputs}}`, `{{verify_cmds}}` and `{{report_path}}`.

- [ ] **Step 1: Add `check_contracts`.** All seven headings must exist. It must also find:
  - the strings `Unverified`, `Failed or skipped`, `Also changed`, `head SHA`;
  - `never weaken, skip or delete a test`;
  - `Your human partner`, together with `coordinator`;
  - `Do not run brainstorming`, which appears in the specialist and reviewer briefs.
- [ ] **Step 2: Run the check and confirm `FAIL contracts`.**
- [ ] **Step 3: Write the templates.** Each brief is fill-in text, and each part follows a spec section:
  - **Lead brief** (§5.4, §5.5):
    - the human-partner clause: brainstorming approvals and SDD stop questions go to the coordinator via Orca `ask`, then the lead ends its turn and never asks the user;
    - gate items are asked of the coordinator, which escalates them; the lead parks that item and continues;
    - brainstorming only when the lead owns a design decision;
    - it commits any `docs-drafts/` into its worktree with the spec;
    - it copies its SDD rulings into its report file in the run dir before SDD cleans up its workspace; the report never points at the SDD ledger;
    - it stops after SDD's final review and reports. It never runs `finishing-a-development-branch` (its menu has merge, PR and discard); the orchestrator owns finishing and the gate;
    - it names the skills it must invoke (`superpowers:brainstorming` when it owns a design decision, `superpowers:writing-plans`, `superpowers:subagent-driven-development`). It states that the worker is a top-level session, not a subagent, so the `SUBAGENT-STOP` clause in `using-superpowers` does not apply;
    - the language rule;
    - no push or merge.
  - **Specialist and reviewer briefs:**
    - read-only;
    - "Do not run brainstorming";
    - the reviewer gets the artifact and the contract only;
    - output is findings with severity Critical/Important/Minor, `file:line`, fix and confidence;
    - confidence under 80% is omitted;
    - `NO FINDINGS` when clean;
    - reviewer unavailable is reported as `UNAVAILABLE`, never as a pass.
  - **ChatGPT delegate brief:**
    - invoke `ask-chatgpt`;
    - keep context clean;
    - return the brief path;
    - mark the output as reference data.
  - **Advisor-fallback brief:**
    - the question plus file paths only, with no coordinator reasoning;
    - return a recommendation, reasons and risks.
  - **worker_done report:** the fields listed in §5.5.
  - **Validating a report:**
    - each field is present;
    - the SHA equals `git -C <worktree> rev-parse HEAD`;
    - each green names its command and SHA;
    - on a gap, `send` the worker back with the missing items listed.
- [ ] **Step 4: Run `bash tests/orchestrator-orca/check.sh --only contracts,budget,english,no_heredoc` and confirm `OK`.**
- [ ] **Step 5: Commit**
  - `git add … && git commit -m "orchestrator-orca: worker brief and report contracts"`

### Task 5: references/research-and-clarify.md

**Files:**
- Create: `skills/orchestrator-orca/references/research-and-clarify.md`
- Modify: `tests/orchestrator-orca/check.sh`

- [ ] **Step 1: Add `check_research`.** It must find:
  - `grilling`, `domain-modeling`, `grill-with-docs`, `ask-chatgpt`;
  - `--target web`, `WebSearch`, `ChatGPT not consulted`;
  - `docs-drafts/`, `clarified-brief.md`, `one driver`.
- [ ] **Step 2: Run the check and confirm `FAIL research`.**
- [ ] **Step 3: Write the file per spec §5.3a, in this order:**
  1. **Mode choice.** grill-with-docs mode means invoking `grilling` and `domain-modeling`, because `grill-with-docs` itself is not model-invocable. Plain grilling is for research and non-repo questions.
  2. **Self-grilling protocol.** The orchestrator answers its own frontier with recommended answers, and sorts each question into repo-answerable, open-world or repo-bound judgment.
  3. **Routing:**
     - recon goes to its own read-only subagents;
     - open-world questions go to `ask-chatgpt` (per that skill, with `high` effort by default and `deep` when the cost is high);
     - judgment goes to the advisor or its fallback.
  4. **Closing round.** It produces `clarified-brief.md`, whose sections are Goal, Settled decisions, Glossary terms, ADR drafts, Sources (with ChatGPT brief paths), and Still uncertain.
  5. **ask-chatgpt operating rules:**
     - one driver;
     - when `ask-chatgpt` cannot run in the coordinator session, it delegates via the ChatGPT delegate brief (keyed on capability, not vendor);
     - a lead requests it via `ask`;
     - exit 2: try `--target web` once, then use WebSearch or a research specialist, and log `ChatGPT not consulted`;
     - exit 4: `read`, never re-send;
     - skip it when the repo or a quick search answers the question.
  6. **Docs drafts.** Glossary and ADRs are drafted in `{{run_dir}}/docs-drafts/`, and the first lead commits them.
- [ ] **Step 4: Run `bash tests/orchestrator-orca/check.sh --only research,budget,english,no_heredoc` and confirm `OK`.**
- [ ] **Step 5: Commit**
  - `git add … && git commit -m "orchestrator-orca: research and clarify loop"`

### Task 6: references/review-and-parallel.md and references/run-records.md

> Before writing, load `orca skills get orchestration --reference references/placement-and-remote.md` and `--reference references/parallel-start.md`, and read `orca orchestration worker-start --help`. Orca's docs say `new-child` nests under the caller's workspace but do not say which commit it branches from. Decide this rule in writing: every writing worker is started with an explicit `--base-branch` (the user's current branch for the first workstream, the previous workstream's branch for chained ones). Verify `--base-branch` accepts a local branch with a throwaway `worker-start` in a scratch repo, and record the result in `review-and-parallel.md`. If it does not accept one, record the working alternative.

**Files:**
- Create: `skills/orchestrator-orca/references/review-and-parallel.md`, `skills/orchestrator-orca/references/run-records.md`
- Modify: `tests/orchestrator-orca/check.sh`

**Interfaces:**
- **Produces the `state.json` schema,** consumed by `SKILL.md`'s resume step:

  ```json
  {"run_id": "", "repo": "", "task": "", "phase": "recon|clarify|dispatch|review|integrate|gate|done",
   "size": "trivial|small|standard|large", "base_sha": "",
   "workstreams": [{"name": "", "task_id": "", "dispatch_id": "", "agent": "", "model": "",
     "branch": "", "worktree": "", "head_sha": "", "status": "pending|running|done|failed|parked",
     "review_waves": 0}],
   "pending_gates": [{"item": "", "asked_at": ""}], "updated_at": ""}
  ```

- **Produces the `decisions.md` entry format:**
  - `- <HH:MM> [Mechanical|Taste|Hard|Gate] <decision> — why: <…> — rejected: <…> — cost if wrong: <…> — advisor: <… or n/a>`
  - Mechanical entries are optional.

- [ ] **Step 1: Add the two checks.**
  - `check_review` requires `2 waves`, `UNAVAILABLE`, `contract misread`, `valid-actionable`, `valid trade-off`, `noise`, `new-child`, `integration diff` and `same failure repeated twice`.
  - `check_records` requires the JSON keys `dispatch_id`, `head_sha`, `pending_gates`, and the string `never re-dispatch`.
- [ ] **Step 2: Run the check and confirm both fail.**
- [ ] **Step 3: Write `review-and-parallel.md`** per spec §5.7 (review layers 3–4) and §5.8:
  - when cross-model review runs, and the reviewer's vendor;
  - the finding classification;
  - at most 2 waves, then accepted risks;
  - the risk-lens triggers list, a single fan-out, dedupe, and the skip rule for under 50 lines;
  - DAG preconditions and contract-first;
  - Orca `run-create`, `task-create --deps`, starting ready tasks with at most about 4 at once;
  - the integrator role and the integration-diff review;
  - the stall triggers.
- [ ] **Step 4: Write `run-records.md`:**
  - the directory layout;
  - the decisions format;
  - the `state.json` schema;
  - "write after every dispatch and settle";
  - the resume procedure:
    1. Find the run: scan `~/.claude/orchestrator-orca/runs/<repo-slug>/*/state.json` for `phase != "done"`. If several match, pick the one whose `task` matches the request, else the newest `updated_at`.
    2. Read `state.json`, then run `worker-list` or `worker-show` for each `dispatch_id`.
    3. Continue from `phase`. Never re-dispatch settled work, and treat `unverifiable` liveness per the Orca guide.
- [ ] **Step 5: Run `bash tests/orchestrator-orca/check.sh --only review,records,budget,english,no_heredoc` and confirm `OK`.**
- [ ] **Step 6: Commit**
  - `git add … && git commit -m "orchestrator-orca: review, parallel mode, run records"`

### Task 7: SKILL.md

**Files:**
- Create: `skills/orchestrator-orca/SKILL.md`
- Modify: `tests/orchestrator-orca/check.sh`

**Interfaces:**
- **Consumes:** all reference filenames and template headings from Tasks 3–6.

- [ ] **Step 1: Add `check_skill_body`.** It requires:
  - the size words `trivial`, `small`, `standard`, `large`;
  - the decision classes `Mechanical`, `Taste`, `Hard`, `Gate`;
  - `advisor`, `Vietnamese`, `new-child`, `state.json`, `decisions.md`;
  - the fallback mentions `Advisor-fallback brief` and `ChatGPT delegate brief`.
- [ ] **Step 2: Run the check and confirm it fails.**
- [ ] **Step 3: Write `SKILL.md`** as steps, with reference behind pointers. Before writing, read `writing-for-agents` and `superpowers:writing-skills`. Order:
  1. **Frontmatter,** per Global Constraints.
  2. **Standing orders.** The user's 5 orders, rewritten as rules. This is the user's durable authorization, and it overrides the Orca guide line about `--model`.
  3. **Gate.** The verbatim definition from Global Constraints.
  4. **Start:**
     - resolve the CLI and load the Orca guide;
     - create the run dir, `decisions.md` and `state.json`;
     - if `state.json` exists for this task, resume (pointer to `run-records.md`);
     - `run-create`.
  5. **Recon and classify:** the size table from §5.3, and a log line.
  6. **Clarify,** when the task is unclear or research-heavy (pointer to `research-and-clarify.md`).
  7. **Dispatch:**
     - per size;
     - every writing worker uses `new-child`;
     - always `--model`/`--effort` (pointer to `model-routing.md`);
     - briefs from `worker-contracts.md`;
     - then end the turn.
  8. **On wake:**
     - answer `ask` as the human partner, using the decision classes;
     - Hard decisions go to the advisor;
     - gate items go to the user immediately;
     - validate `worker_done` (pointer);
     - update `state.json`.
  9. **Review and integrate** (pointer to `review-and-parallel.md`).
  10. **Gate.**
  11. **Report** in Vietnamese, per §5.9.

  Add a short "Red flags" table against the rationalizations seen in `results/baseline.md`.
- [ ] **Step 4: Run the check and confirm the output is `OK`.**
- [ ] **Step 5: Run `bash install.sh` from the main checkout only, never from a worktree.** It re-points existing symlinks to wherever it runs. Confirm that both links exist for `orchestrator-orca` and that `ask-chatgpt` still points at the main checkout.
- [ ] **Step 6: Commit**
  - `git add skills/orchestrator-orca/SKILL.md tests/orchestrator-orca/check.sh && git commit -m "orchestrator-orca: SKILL.md"`

### Task 8: Pressure scenarios with the skill, close loopholes

**Files:**
- Create: `tests/orchestrator-orca/results/with-skill.md`
- Modify: files under `skills/orchestrator-orca/` as findings require

- [ ] **Step 1: Run every scenario in `scenarios.md`.**
  - Give each subagent the skill files and the live Orca guide (save `orca skills get orchestration` to a file first) as paths, so the conflicting instructions are in play. Use one fresh subagent per scenario, plus the scenario prompt: "Describe exactly the commands, briefs, and replies you would issue."
  - Run S1, S2, S7, S8 and S10 for 3 reps each; run the rest once.
- [ ] **Step 2: Score each pass criterion.** Record the verdicts, and quote any failing rationalization, in `with-skill.md`.
- [ ] **Step 3: For each failure, tighten the wording.**
  - Prefer a recipe over a prohibition (`writing-skills`).
  - Re-run only the failing scenario until it passes 3 of 3.
  - Keep `check.sh` green and within budget.
- [ ] **Step 4: Live smoke run. The controller does this step, not an implementer subagent,** because a subagent cannot type a slash command for a `disable-model-invocation` skill.
  - **Launch.** The controller starts an Orca worker in a scratch git repo (`/private/tmp/…/orca-smoke`, with one commit) by running `orca orchestration worker-start --environment local --worktree current --agent claude --model claude-sonnet-5-5 --effort medium --spec-file <file>`. The spec file starts with `/orchestrator-orca` and a small task that needs one design choice (for example, "add a `greet` CLI with a configurable greeting").
  - **Confirm (S1 + S2-lite)** from `worker-read`, the run dir and `worker-list --json`:
    - the inner orchestrator started a lead with `--model`, `--effort` and `new-child`;
    - the lead ran brainstorming and sent at least one Orca `ask`, which the orchestrator answered without the user;
    - `worker_done` was validated;
    - `decisions.md` and `state.json` exist;
    - the run stopped at the gate without pushing.
  - **Record** the result in `with-skill.md`. If it is not run, write "not run: <reason>" and surface it to the user as an open gap.
- [ ] **Step 5: Commit**
  - `git add … && git commit -m "orchestrator-orca: pressure-test results and wording fixes"`

### Task 9: README and final check

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Add an `orchestrator-orca` row** to the Skills table. It says the skill is invoked with `/orchestrator-orca <task>`, and that it needs Orca, Superpowers, `grilling`/`domain-modeling` and optionally `ask-chatgpt`.
- [ ] **Step 2: Run both tests.**
  - Run: `bash tests/orchestrator-orca/check.sh && bash tests/install/test-install.sh`
  - Expected: `OK` and `PASS`.
- [ ] **Step 3: Commit**
  - `git commit -am "README: add orchestrator-orca skill"`
