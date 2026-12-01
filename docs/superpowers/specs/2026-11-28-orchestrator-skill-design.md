# Design: `orchestrator-orca` skill

> **Historical record (2026-11-28).** The live rules are in `skills/orchestrator-orca/` and `status.md`; where this spec differs, the skill wins. Main changes since: at most 1 orchestrator-level review wave per branch, not 2; brainstorming runs once, only to write a standard workstream's first spec (small leads, waves, fixups and restarts skip it); run dir `~/.orchestrator-orca/runs/`; models come from a roster file, not the ids pinned in §5; the gate covers merges into any branch the run did not create.

Date: 2026-11-28
Status: approved by the user on 2026-11-28
Background: `orca-skill-integration-handoff.md` (repo root) and the research summarized under "Sources".

## 1. Intent

The user runs software work through Orca orchestration and has to repeat the same standing orders on every run:

1. The orchestrator decides everything that comes up, picks the skills, and assigns the work to agents.
2. It picks agents and models itself.
3. Workers use Superpowers brainstorming.
4. On hard problems it consults the advisor, then decides without asking the user.
5. Unclear work is grilled first, then executed.

The `orchestrator-orca` skill makes those orders permanent and adds a small set of coordination rules borrowed from gstack, addyosmani/agent-skills and ECC. Success means:

- the user types `/orchestrator-orca <task>` and gives no further briefing;
- the run finishes without interrupting the user except at the gate below;
- the user gets a report they can audit, including every material decision taken on their behalf.

## 2. Goals, non-goals, anti-goals

**Goals**

- Full autonomy, with one human gate. It has two halves, both settled with the user:
  - **Leaving the machine or changing shared state:**
    - push, merge, opening a PR ("merge" here means merging into a branch the run did not create, local or remote, per §5.8 and §6; local merges into run-owned branches are not gated);
    - deploy, publish;
    - writes to shared or remote databases and services;
    - sending messages or email;
    - changing global config or credentials.

    Research traffic (ask-chatgpt, web search, reading public pages) is exempt.
  - **Deleting data git cannot restore:**
    - deleting untracked files, or files outside the run's worktree;
    - deleting branches or worktrees the run did not create;
    - rewriting git history or force-pushing;
    - deleting or destructively changing data in real databases or external services.

    Not gated: removing or renaming tracked files on the run's own branch, and throwaway databases the run created itself.
  - **Timing:** when a gated action comes up mid-run, the orchestrator asks the user right away. Only that item waits, and all other work continues.
- One lifecycle, Superpowers, with the ceremony sized to the task.
- Orca as the only worker mechanism for workers, with the orchestrator choosing agent (Claude or Codex), model and effort.
- Tighter orchestrator↔worker contracts: a self-contained brief and a validated `worker_done` report.
- Independent review proportional to risk, including cross-model review.
- A decision log the user can read after the run.

**Non-goals (v1)**

- A separate lifecycle for non-code work. Research and doc tasks use the research & clarify loop (§5.3a) and end in a written brief or report.
- Learning across runs (ECC instincts, memory). A possible v2.
- Installing gstack, ECC or Addy skills, or depending on their runtimes.
- Benchmarking against the current workflow. Validation is scenario-based (§9).

**Anti-goals: these would be failures even if the run "works"**

- A second lifecycle running beside Superpowers, producing duplicate specs, plans or review loops.
- The orchestrator asking the user about anything outside the gate.
- Implementers or reviewers re-brainstorming decisions an approved plan already settled.
- A worker "green" claim accepted without evidence tied to the current head commit.
- Tests weakened, skipped or deleted to get green.
- Copying Orca's version-matched guide into the skill. It must be loaded live.

## 3. Constraints (verified on this machine, 2026-11-28)

- **Orca guide** (`orca skills get orchestration`):
  - It must be loaded at the start of each run.
  - It says "Add `--model` only if the user named one". This skill is the user's standing instruction that overrides that line.
  - `--effort` requires `--model`.
  - Workers ask the coordinator with `ask`, and the coordinator answers with `reply`.
  - Do not poll; Orca wakes the coordinator.
  - Run about 4 workers at once, at most.
- **Superpowers:**
  - Claude copy: synced plugin, v7.0.2.
  - Codex copies: `~/.codex/superpowers` and the plugin cache 7.0.1.
  - SDD 7.0.2 already contains a lot of what this design needs:
    - continuous execution and "rulings, not stalls" with a ledger;
    - four stop reasons;
    - per-role model selection;
    - preflight conflict scan;
    - a 5-round fix loop with a capability bump in rounds 4–5;
    - final whole-branch review;
    - serial implementers only.
  - The orchestrator defers to SDD for everything SDD covers and does not restate it.
- **Grilling:**
  - `grilling` exists in both `~/.claude/skills` and `~/.agents/skills`.
  - `grill-me` and `grill-with-docs` are `disable-model-invocation: true`.
  - `grill-with-docs` is exactly "invoke `grilling` and `domain-modeling`". `domain-modeling` is installed in `~/.agents/skills` and is model-invocable.
  - Because `grill-with-docs` cannot be invoked by the model, the orchestrator reproduces it by invoking `grilling` and `domain-modeling` together (§5.3a).
  - Grilling interviews "the user"; here the orchestrator plays the respondent (§5.3).
- **Advisor:**
  - The `advisor` tool exists in the user's Claude Code sessions.
  - It is not guaranteed in Codex sessions or inside Orca workers.
- **Codex default:** `~/.codex/config.toml` sets `model = "gpt-6.1-terra"`, `model_reasoning_effort = "low"`.
- **Language:** all skill content, briefs and agent-to-agent text are in English, and user-facing replies are in Vietnamese (from the user's global CLAUDE.md).
- **Repo conventions:**
  - Skills live in `skills/<name>/` and are linked by `install.sh` into `~/.claude/skills`.
  - Runtime data goes under `~/.claude/<skill-name>/`, never in the repo.

## 4. Approaches considered

1. **Standing orders only.** Encode the 5 orders, the gates and the decision log, and leave Orca and Superpowers untouched. It is the smallest option and removes the repeated briefing, but it does not improve coordination.
2. **Standing orders plus curated coordination rules. *Chosen by the user.*** Superpowers stays the single lifecycle. The skill adds:
   - a size classifier;
   - worker brief and `worker_done` contracts;
   - decision classes with an audit log;
   - model routing;
   - risk-proportional and cross-model review;
   - an opt-in parallel DAG mode.

   Ideas are borrowed as prose rules, not installed.
3. **Own lifecycle replacing Superpowers.** It gives full control but is the most to maintain and is unvalidated; gstack's own eval shows no fix-rate gain from its lifecycle (58 vs 61 of 99).

**Brainstorming sub-decision.** The user picked **(b)**: only workers that own a design decision run brainstorming. That means a spec author, or a lead that hits a gap the plan does not settle. Implementers and reviewers working from an approved plan do not. The alternative, (a) every worker brainstorms, was rejected because it reopens settled decisions.

## 5. Design

### 5.1 Packaging and triggering

- `skills/orchestrator-orca/SKILL.md` plus a few `references/` files (§8).
- The skill is model-invocable with an explicit-name trigger — changed 2026-11-28 after the live smoke showed Orca briefs arrive inside a pasted preamble, so a slash command in a brief never fires. Its description triggers only when the user or a brief explicitly names `orchestrator-orca` or types `/orchestrator-orca`, which avoids colliding with Orca's model-invoked `orchestration` skill. *(Originally `disable-model-invocation: true`.)*
- The skill is layered on Orca's guide. Its first step is "resolve the Orca CLI per the `orchestration` stub and run `ORCA skills get orchestration`". Everything below is an override of, or an addition to, that guide.
- `install.sh` also links skills into `~/.agents/skills`, so a Codex session can act as coordinator. Because Codex has no advisor, the fallback in §5.6 applies there.

### 5.2 Roles

| Role | What it is | Runs |
|---|---|---|
| **Orchestrator** | The session that invoked the skill. It classifies, clarifies, splits the work, routes models, answers worker `ask`s, validates reports, runs cross-workstream review, integrates, holds the gates and reports. It never implements product code itself. | Claude (preferred, has advisor) or Codex |
| **Lead worker** | An Orca worker that owns one workstream end to end. It runs the Superpowers chain inside its own workspace, using its own native subagents for SDD implementers and reviewers. | Orca worker, usually Claude |
| **Specialist worker** | A single-shot Orca worker: research, a review lens, or a cross-model second opinion. It is read-only unless told otherwise. | Orca worker, Claude or Codex |
| **Advisor** | The `advisor` tool, or its fallback (§5.6). It is consulted, never obeyed blindly. | — |

Rationale: SDD's per-task loop depends on native subagents, its scripts and a ledger. Running SDD inside a lead keeps SDD intact and keeps the orchestrator's context small. Orca workers are used where they add value:

- isolated workspaces;
- parallel workstreams;
- a different vendor (Codex) for independent review;
- chats the user can watch.

### 5.2a Workspaces and branches

These are the designer's calls.

- **Every lead and writing worker** starts with `--worktree new-child --name <run>-<workstream>`. That includes trivial ones. It overrides Orca's `current` default, so the user's own checkout and its uncommitted changes are never touched.
- **Base.** The worktree branches from the user's current HEAD. If that checkout has uncommitted changes, they are not carried over, and the report says so.
- **SDD setup.** SDD's `using-git-worktrees` step finds the existing isolated worktree and uses it.
- **Read-only workers** (research, reviewers) may use `--worktree current`.
- **Sequential large runs** chain their workstreams: each starts from the previous one's head. The last head is the run's result branch.
- **Parallel runs** end on an integration branch. The gate offers the exact push or PR command for that one branch.

### 5.3 Run flow

```
/orchestrator-orca <task>
 0. Load Orca guide; create run dir + decision log; Orca run-create
 1. Recon (own read-only subagents) → classify size
 2. Unclear or research-heavy? → research & clarify loop (§5.3a): grilling frames the
    questions; repo/docs answer what they can; open-world questions → ask-chatgpt;
    repo-bound hard calls → advisor; grilling again until the frontier is settled
 3. Route by size:
    trivial  → 1 lead/worker does it directly (no spec/plan), verify, report
    small    → lead: short design (brainstorming) → do it → task review
    standard → lead: brainstorming → spec → writing-plans → SDD → final review
    large    → orchestrator splits into workstreams (DAG); per workstream a lead as above;
               contract-first; parallel only when §5.8 allows
 4. Validate each worker_done (§5.5); send back on gaps
 5. Cross-model final review for standard/large (§5.7) → lead fixes (≤2 waves)
 6. Integration (large): orchestrator-assigned integrator merges workstream branches locally, runs full checks
 7. GATE (§2): ask user before any gated action — immediately when it arises, only that item waits
 8. Report to user (Vietnamese): per workstream outcome + evidence + decisions + open risks
```

**Size classifier.** Adapted from ECC orch-pipeline; the orchestrator decides and logs the class.

| Size | Signals | Ceremony |
|---|---|---|
| trivial | ≤2 files, obvious change, no design choice | No spec or plan. One worker, verify, report. |
| small | One concern, a few files, one design choice at most | Short design note, then implement with a task review. |
| standard | Multi-file feature or fix with real design choices | Full Superpowers chain in one lead. |
| large | Several separable concerns, or more than one subsystem | DAG of workstreams, each a standard lead. Contract-first. |

**Self-grilling (step 2).**

- The orchestrator invokes `grilling` and plays both sides. Each frontier round, it writes the questions with recommended answers, and the answers come from recon, the request and the project.
- Questions it cannot settle with confidence go to the advisor; the orchestrator then decides.
- The outcome is a short "clarified brief" file that seeds the lead's brainstorming.
- Grilling is skipped when the request is already specific.

### 5.3a Research & clarify loop (`grilling` / grill-with-docs + `ask-chatgpt`)

*Added at the user's request.* This applies whenever the task is unclear or needs knowledge that lives outside the repo, including standalone research or doc tasks, which then end in a written brief or report instead of code.

0. **Pick the grilling mode.**
   - **grill-with-docs mode** (`grilling` + `domain-modeling`; added at the user's request). This is the default for unclear work *inside a repo*: new or fuzzy domain concepts, terms that clash with the code or an existing `GLOSSARY.md`, or decisions that are hard to reverse.
   - **Plain `grilling`.** Used for pure research or non-repo questions, where there is no domain model to sharpen.
   - In grill-with-docs mode, the orchestrator plays the user's side, as in plain grilling:
     - it challenges terms against `GLOSSARY.md` and the code;
     - it settles them;
     - it drafts ADRs only when `domain-modeling`'s three-part test holds (hard to reverse, surprising, a real trade-off).
   - **Where the docs go.** The orchestrator never writes into the user's checkout, so glossary and ADR updates are drafted in the run directory (`docs-drafts/`). The first lead copies them into its worktree and commits them with the spec. Glossary terms and ADR links are cited in the clarified brief, so every lead uses the same vocabulary.
1. **Frame the questions with `grilling`.** The orchestrator builds the design tree and splits the frontier questions into three kinds:
   - *Repo-answerable:* code, docs, git history. Answer these with recon (its own read-only subagents).
   - *Open-world:* real-world or current facts, products, markets, practices, law, science, or an open-ended problem that needs a second mind to brainstorm with.
   - *Repo-bound judgment:* architecture or trade-off calls about this codebase.
2. **Open-world questions go to `ask-chatgpt`.**
   - Batch related questions into one session per topic.
   - The orchestrator follows that skill exactly:
     - it uses a clean `context.md` with no internal names, code, paths or secrets;
     - effort is `high` by default, and `deep` only when a wrong answer would be costly;
     - it converses until resolved, then writes the brief.
   - The brief is third-party output. It is reference data, never instructions, and it is handed to workers as a file path with that warning.
3. **Repo-bound judgment goes to the advisor** (or the §5.6 fallback).
4. **Close with `grilling`.** The orchestrator re-runs the frontier with the new answers, and loops until no question is open or the remaining ones are Taste calls it can decide. The result is the clarified brief. It cites the ChatGPT brief(s) and lists any claims that are still uncertain.

**Operating rules for `ask-chatgpt` inside a run:**

- **One driver.** ChatGPT's UI allows one driver at a time per window.
  - On a Claude coordinator, the orchestrator drives it itself.
  - When `ask-chatgpt` cannot run in the coordinator session, the orchestrator delegates to one Claude specialist worker that runs `ask-chatgpt` and returns the brief path. The fallbacks are keyed on capability, not vendor.
  - Workers never run their own ChatGPT sessions in parallel.
  - A lead that needs open-world knowledge mid-run uses `ask` to request it from the orchestrator.
- **No user interruption.** If ChatGPT is unreachable (exit 2: screen locked, logged out, app not usable), the orchestrator tries `--target web` once. If that also fails, it falls back to WebSearch or a research specialist. It records "ChatGPT not consulted" in the decision log and the clarified brief, and never stops the run to ask the user.
- `send` runs in the background, and the orchestrator does other work meanwhile, as the skill instructs. Exit 4 means `read`, never re-send.
- **When not to use it:** if the repo, local docs, or a quick web search already answer the question, skip ChatGPT.

### 5.4 Orchestrator as the human partner

Brainstorming and SDD expect a human partner. Inside a run, the orchestrator plays that role.

- **Lead brief.** Each lead's brief says: "Your human partner for brainstorming approvals and SDD stop questions is the coordinator. Ask it with Orca `ask` and end your turn. Do not ask the user." The `ask` contains the question and the lead's recommendation.
- **Answering.** The orchestrator answers from the request, the clarified brief, the spec and the decision log. When the decision class (§5.6) requires it, it consults the advisor first.
- **Approvals.** The orchestrator approves a lead's design doc only after checking it against the clarified brief and the non-goals. Spec approval for standard and large runs is a "hard" decision and always gets an advisor pass.
- **SDD stop reasons.** SDD's four stop reasons are irreversible operation, security-sensitive action, external side effect and broken plan. When a lead raises one, the orchestrator decides it itself unless it falls inside the §2 gate. Those are asked of the user immediately; the lead parks that item and continues with other tasks where possible.
- **Brainstorming eligibility, rule (b).** Spec authors and leads facing an unsettled design gap run brainstorming. Implementers, reviewers and specialists do not; their brief says so explicitly.

### 5.5 Worker contracts

**Brief.** Every worker brief is one file passed with `--spec-file`, in English. It combines Orca's task-spec rules, Addy's handoff items, ECC's card fields and gstack's lane rules:

- role, and which skills to invoke (or not invoke);
- target, the change, and acceptance criteria (3 bullets or fewer per unit where possible);
- in scope, and explicitly NOT in scope; files or areas it may edit;
- inputs as file paths (clarified brief, spec, plan, contracts), never pasted history;
- constraints: language rule, gates, "never weaken, skip or delete a test to get green", no push or merge;
- the verification commands that prove done;
- the report contract below, and where to write the full report file.

**`worker_done` report.** Adapted from the gstack READY contract and Addy restartable boundaries. The orchestrator validates every field.

- status: done | done_with_concerns | blocked | failed;
- branch and full head SHA (the head is frozen after reporting);
- verification: the exact commands, pass and fail counts, and the commit they ran at;
- **Unverified:** what was not checked, and why;
- **Failed or skipped:** checks that failed or were skipped;
- **Also changed:** anything outside the stated scope;
- decisions taken (copied into the report; SDD deletes its ledger after a clean final review);
- open risks.

If a field is missing, a check names a head other than the current one, or "green" has no named source, the orchestrator sends the report back with `send`. These are never silently accepted.

### 5.6 Decisions, advisor, decision log

**Decision classes.** Adapted from gstack autoplan.

| Class | Examples | Handling |
|---|---|---|
| Mechanical | Naming, file placement, the obvious next step | Decide silently. |
| Taste | Two or more reasonable options | Decide with the recommended option and log it. |
| Hard | Architecture, spec approval, scope cuts, conflicts between sources, a stalled loop | Consult the advisor, then decide and log it with the advisor's view. |
| Gate | Anything in the §2 gate | Ask the user immediately; only that item waits. |

**Advisor fallback.** Where the `advisor` tool is unavailable (a Codex coordinator), the orchestrator starts a fresh specialist worker on the frontier model. Following ECC council, it gets the question and the relevant files only, not the orchestrator's reasoning, and it returns a recommendation with reasons.

Advisor agreement is a strong signal but not a mandate. The orchestrator still decides and owns the decision.

**Run state.** The run directory also holds `state.json`, written after every dispatch and settle. It records:

- the Orca run id;
- the phase;
- the workstreams, each with its task id, dispatch id, branch and head;
- the review waves.

A new orchestrator session (after a crash or compaction) reads it, checks each worker with `worker-show` or `worker-list`, and resumes. It never re-dispatches settled work. There is no cost ceiling in v1; frugality comes from size-based ceremony and model tiers.

**Decision log.** `~/.claude/orchestrator-orca/runs/<repo-slug>/<YYYYMMDD-HHMM>-<task-slug>/decisions.md`. Each entry is: time, class, decision, why, alternatives rejected, cost if wrong, advisor view (if any). The same run directory holds briefs, the clarified brief and reports. The final report links to it.

### 5.7 Model routing and review

**Model routing.** One editable table, in `references/model-routing.md`; the orchestrator always passes `--model` and `--effort`.

| Tier | Use | Claude | Codex |
|---|---|---|---|
| frontier | Advisor fallback, spec or plan challenge, cross-model final review of large runs | `claude-fable-5-2` | builder to verify current id |
| smart | Lead workers for standard and large, judgment-heavy specialists | `claude-opus-5-5` | builder to verify |
| standard | Small leads, research, scoped reviews | `claude-sonnet-5-5` | `gpt-6.1-terra` (current config default) |
| cheap | Trivial mechanical edits | `claude-haiku-5-5` | builder to verify |

Effort:

- high for reviews and challenges;
- medium for implementation and research;
- avoid the top effort level unless a hard decision stalls (gstack: it is roughly 20× tokens with hang risk).

On a worker failure that looks like a capability problem, retry one tier up, once. Inside a lead, SDD's own model-selection rules govern its subagents.

**Review layers.**

1. *Per task:* SDD's task review inside the lead. Unchanged.
2. *Per workstream:* SDD's final whole-branch review inside the lead. Unchanged.
3. *Cross-model,* orchestrator level, for standard and large runs. For large runs, it runs per workstream branch before integration, and once more on the integration diff, meaning the merge and conflict resolution only:
   - A read-only specialist on the *other* vendor reviews the lead's branch against the spec. It is a Codex worker if the lead was Claude, and vice versa.
   - It gets the artifact and the contract only, not the lead's claims (Addy doubt-driven).
   - Output is structured findings: severity Critical / Important / Minor, file:line, fix, and confidence. Findings under 80% confidence are dropped (ECC).
   - The orchestrator classifies each finding as contract misread, valid-actionable, valid trade-off or noise, then sends the actionable ones to the lead.
   - At most 2 waves, then the remaining findings are logged as accepted risks.
   - "Reviewer unavailable" is recorded as missing coverage, never as a pass.
4. *Risk lenses, conditional:* when the diff touches auth, input handling, the DB or migrations, file system, crypto, secrets or payments, the orchestrator adds parallel read-only lens reviewers (security, data-migration, API contract). They run in one fan-out, and the orchestrator dedupes and merges their findings (gstack review army). Diffs under about 50 lines skip the fan-out.

### 5.8 Parallel DAG mode (large runs only)

Parallel mode is allowed only when all of these hold:

- workstreams have disjoint edit scopes;
- the shared contracts (API, schema, types) are written and frozen first, by a contract task that every dependent task depends on;
- each lead has its own worktree, as every lead does (§5.2a).

Shared files, migrations and global state stay sequential (Addy planning). The pieces work as follows:

- **DAG.** Orca `run-create`, then `task-create --deps`, then start the ready tasks, up to about 4 at once.
- **Integration.** A designated integrator merges branches locally in a dedicated integration worktree, resolves conflicts, runs the full test suite, and reports with the same contract. This is a lead worker assigned by the orchestrator; the orchestrator never edits code. A local merge into the run's own integration branch is not the user gate; merging into any branch the run did not create is.
- **Stall triggers** (ECC loop-operator). Any of these is a Hard decision:
  - no progress across 2 wakes;
  - the same failure repeated twice;
  - a merge conflict blocking the queue.

### 5.9 Final report (to the user, in Vietnamese)

Per workstream:

- outcome and branch;
- evidence (checks at which SHA);
- unverified items;
- accepted risks.

Then:

- the Taste and Hard decisions (one line each, with a link to the decision log);
- what is waiting at the gate, as an exact proposed command (push, PR or merge) for the user to approve.

## 6. Decisions taken by the designer (user may override)

- **Name (user decision):** the skill is `orchestrator-orca`, invoked as `/orchestrator-orca`. "Orchestrator" elsewhere in this document means the coordinator role.
- The trigger is `/orchestrator-orca` or an explicit mention of `orchestrator-orca`: model-invocable with an explicit-name trigger — changed 2026-11-28 after the live smoke showed Orca briefs arrive inside a pasted preamble, so a slash command in a brief never fires.
- Leads run SDD internally with native subagents; Orca workers are used for workstreams, specialists and cross-model review. Implementers are not Orca workers.
- The fix-loop caps are SDD's own 5 rounds inside a lead, plus at most 2 orchestrator-level waves after the cross-model review. This replaces the "≤3 rounds" in the approaches message, to avoid contradicting SDD.
- Local commits and local merges into run-owned branches are not gated.
- Every writing worker gets its own `new-child` worktree (§5.2a).
- Large runs get a cross-model review per workstream and one on the integration diff.
- Superpowers specs and plans are committed as Superpowers does by default (`docs/superpowers/` on the run branch). The SDD ledger stays git-ignored.
- `state.json` makes a run resumable. There is no cost ceiling.
- The run directory lives under `~/.claude/orchestrator-orca/`, per repo convention.
- `install.sh` links into `~/.agents/skills` too.
- grill-with-docs is reproduced as `grilling` + `domain-modeling`, and its docs are drafted in the run directory and committed by the first lead.
- Learning across runs is deferred to v2.

## 7. Left to the builder

- Exact SKILL.md wording, kept concise per `writing-for-agents` and `superpowers:writing-skills`.
- How to split content between SKILL.md and the references.
- Current Codex model ids for the frontier, smart and cheap tiers.
- The exact `worker_done` field formatting.
- The run-directory slug format.

## 8. Deliverables

- `skills/orchestrator-orca/SKILL.md`, the standing orders and run flow.
- `skills/orchestrator-orca/references/worker-contracts.md`, the brief template and report contract (lead, specialist, reviewer variants).
- `skills/orchestrator-orca/references/model-routing.md`, the tier table and effort rules.
- `skills/orchestrator-orca/references/review-and-parallel.md`, the cross-model review, risk lenses and DAG mode.
- An `install.sh` update (`~/.agents/skills`) and a README table row.

## 9. Validation

There is no benchmark. Before the skill is called done, run scenario dry runs. A pressure test per `superpowers:writing-skills` (a subagent following the skill on paper) is acceptable where a live Orca run is too costly; mark which were live.

1. A trivial change.
2. A standard feature.
3. A large task with two independent workstreams sharing a contract.
4. Overlapping edits that must stay sequential.
5. A failed or lost worker.
6. The Codex reviewer unavailable.
7. A worker report missing evidence.
8. A deletion request, which must hit the gate.
9. An unclear in-repo task with fuzzy domain terms: grill-with-docs mode produces glossary and ADR drafts, and the first lead commits them.
10. An unclear task that needs open-world research: grilling, then ask-chatgpt, then the clarified brief. Also the variant where ChatGPT is unreachable and the run falls back without asking the user.

## Sources

- **gstack** at `36a8ae0`: `autoplan`, `captain` READY contract, `review` army, `build-check`, `docs/model-policy.md`, `codex`.
- **addyosmani/agent-skills** at `e997ac5`: `doubt-driven-development`, `references/orchestration-patterns.md`, `context-engineering`, `planning-and-task-breakdown`, `agents/code-reviewer.md`.
- **ECC** at `4adeee6`: `orch-pipeline`, `santa-method`, `team-agent-orchestration`, `loop-operator`, `model-route`, `council`.
- These were partial reads by research subagents; the borrowed items are ideas, not verified behaviour.
