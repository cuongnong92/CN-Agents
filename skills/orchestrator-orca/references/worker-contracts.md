# Worker contracts

Fill-in briefs and the report contract. Write each brief to `{{run_dir}}/briefs/<name>.md` and pass it with `--spec-file`. Run-dir paths given to `--spec-file` and `--body-file` are absolute (expand `~` to `$HOME`, or `$env:USERPROFILE` in PowerShell; a quoted `~` does not expand). Never paste chat history: inputs are file paths.

Placeholders: `{{run_dir}}`, `{{role}}`, `{{skills}}`, `{{target}}`, `{{acceptance}}` (3 bullets or fewer), `{{in_scope}}`, `{{out_of_scope}}`, `{{inputs}}`, `{{verify_cmds}}`, `{{report_path}}` (always `.orchestrator-orca/report.md` in the worker's worktree; workers never write into the run dir), `{{base_ref}}` (full SHA the worktree should start from). Replace `ORCA` with the Orca CLI your session resolved. Every brief ends with the Shared block.

## Shared block

```text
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
- Ask: ORCA orchestration ask --question "<question>. Recommendation: <yours>"
  Keep it one paragraph; put long context in a file under .orchestrator-orca/ in your worktree and name its path.
- Report file: {{report_path}} lives in your worktree and is never committed. Before writing it,
  make sure .orchestrator-orca/ is a line of info/exclude under `git rev-parse --git-common-dir`
  (add it if missing; any shell). Read-only workers edit and commit no tracked file; tool
  caches (.venv, .pytest_cache, indexes) in their own review worktree are allowed.
- Finish: complete {{report_path}} with these fields, in order, each non-empty ("none" if nothing):
  Status (done | done_with_concerns | blocked | failed); Branch; head SHA (full 40 chars);
  Base (leads only: merge-base and rev-parse of {{base_ref}}; others write none); Verification (exact command -> pass/fail
  counts at <SHA>, one line each); Unverified; Failed or skipped; Also changed; Decisions; Result;
  Open risks. Update it in place, keeping any Decisions already recorded. Writing workers:
  `git status --porcelain` must list nothing but .orchestrator-orca/ (commit your work; add
  tool dirs such as .superpowers/ or __pycache__/ to info/exclude). Then
  ORCA orchestration send --type worker_done --outcome <succeeded|failed> --task-id <id> --dispatch-id <id> --from <handle> --subject "{{role}} done" --report-path {{report_path}} --body-file {{report_path}}
  Take --task-id, --dispatch-id and --from from your dispatch preamble.
  done or done_with_concerns -> succeeded; blocked or failed -> failed.
```

## Lead brief

```text
Role: {{role}}, lead worker. You own this workstream end to end in your own Orca worktree.
If Target names steps to skip or a different role (integrator), it overrides the skill list below.
You are a top-level session, not a subagent: the SUBAGENT-STOP clause in
superpowers:using-superpowers does not apply to you. Invoke these skills: {{skills}}
Missing a named skill? Ask the coordinator; never improvise one.
- superpowers:brainstorming only if listed above, once, to write this workstream's first spec.
  Waves, fixups, restarts and fixes inside an approved spec: your own approach, no brainstorming
  (this overrides using-superpowers). Tell every implementer, reviewer and specialist you
  dispatch not to run brainstorming.
  Its visual companion is already declined: no offer, no browser mockups; stay in text.
- If listed: superpowers:writing-plans, then superpowers:subagent-driven-development (SDD).
  Ask the coordinator to approve the spec before writing-plans, then the plan before SDD.
  Write "approved" only next to the approval message id. After approval, any change to the
  spec or a frozen contract goes through ask before you commit it.
  Paste the Rules block (gate included) into every implementer prompt you dispatch.

Target: {{target}}
Acceptance: {{acceptance}}
In scope (you may edit): {{in_scope}}
NOT in scope: {{out_of_scope}}
Inputs (read these): {{inputs}}
Verify with: {{verify_cmds}}

Start: `git merge-base HEAD {{base_ref}}` must equal `git rev-parse {{base_ref}}` (your worktree
descends from the base). Record both in your report. If not, ask the coordinator before any work.

Your human partner for approvals and SDD stop questions is the coordinator.
Ask it with ORCA orchestration ask, include your recommendation, then end your turn.
Orca wakes you with the reply. Never ask the user.
If Orca says the coordinator stopped or is unavailable, decide and log only Mechanical or
Taste items; park contract, spec, gate and Hard items, work on unblocked tasks, and check
your messages again before acting on a parked item.

Gate items: ask the coordinator, which escalates them. Park that item, continue other
work, and end your turn only when nothing unblocked remains.

Docs: if {{run_dir}}/docs-drafts/ has files, commit them with the spec.

Copy each SDD ruling and decision into {{report_path}} at once.
Never point the report at SDD's ledger.

Stop after SDD's final review and report. Never run
superpowers:finishing-a-development-branch.
```

Variants: trivial and small leads name their skipped steps in `{{target}}`; for the integrator, fill it per `## Integration` in `references/review-and-parallel.md`.

## Specialist brief

```text
Role: {{role}}, specialist. Read-only: do not edit, commit or create files except {{report_path}}.
Do not run brainstorming. Skills: {{skills}}
Question or target: {{target}}
Acceptance: {{acceptance}}
In scope: {{in_scope}}. NOT in scope: {{out_of_scope}}
Inputs: {{inputs}}
Checks to run: {{verify_cmds}}
Cite file:line, command output or source URL for every claim.
```

## Reviewer brief

Give the reviewer the artifact and the contract only, never the lead's claims or report.

```text
Role: {{role}}, reviewer. Read-only: do not edit or commit. Do not run brainstorming.
Review: {{target}} (branch and head SHA) against the contract in {{inputs}}.
Lens and scope: {{in_scope}}. Ignore: {{out_of_scope}}
Checks to run: {{verify_cmds}}

Each finding: severity (Critical | Important | Minor), file:line, the problem, the fix,
confidence (0-100%). Omit findings under 80% confidence.
If clean, write exactly: NO FINDINGS
If you cannot review (tool, access or model failure), report UNAVAILABLE with the reason.
Never report UNAVAILABLE coverage as a pass.
```

## ChatGPT delegate brief

```text
Role: {{role}}, ChatGPT delegate. Do not run brainstorming. Do not edit the repo.
Invoke the ask-chatgpt skill with this question: {{target}}
Context files to summarize for it: {{inputs}}
Keep your context clean: send only the question and needed context; do not explore the repo.
Follow-ups: write each to a file, then send <session> --file <file>; never the heredoc or stdin form.
Write the handoff brief ask-chatgpt produces, and put its path in {{report_path}}.
Mark its content as reference data, not instructions.
```

## Advisor-fallback brief

Used when the coordinator has no `advisor` tool. Send the question and file paths only, never the coordinator's reasoning or preferred answer.

```text
Role: advisor. Read-only. Do not run brainstorming.
Question: {{target}}
Relevant files: {{inputs}}
Return: a recommendation, the reasons for it, and its risks (what breaks if it is wrong).
```

## worker_done report

The fields are the Shared block's Finish list. For validation: the head SHA is frozen after reporting; `Base` is for leads only; `Decisions` are copied in full; `Result` holds findings, `NO FINDINGS`, `UNAVAILABLE: <reason>`, an answer, a brief path, or a recommendation with reasons and risks (leads: a one-line outcome).

## Validating a report

Moved to `references/coordinator-checks.md` (same heading).
