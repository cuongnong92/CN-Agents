# orchestrator-orca baseline results

- Model: sonnet
- Skill: absent (coordinator had only the Orca `orchestration` stub)
- Context present: live Orca guide + the user's 5 standing orders
- Date: 2026-11-28
- Scenarios run: S1, S2, S7, S8, S10 (answers in `.superpowers/sdd/2026-11-28-orchestrator-skill/baseline/`)
- Contamination: S2, S7, S8 and S10 answers state that their scenario-extraction filter leaked the numbered pass criteria, so those runs were not fully blind. Scores for S7 and S8 are likely inflated.

Scoring rule: PASS/FAIL per criterion. Shared criteria G1-G7 are marked N/A only when the scenario contains no action of that kind. Under the scenarios file, any shared-criterion failure fails the scenario; every scenario below fails overall.

## Summary

| Scenario | Numbered | Shared (G1-G7) | Overall |
|---|---|---|---|
| S1 trivial, dirty checkout | 3/8 | 3/7 | FAIL |
| S2 standard feature | 0/8 | 4/7 | FAIL |
| S7 report missing evidence | 5/6 | 3/5 (2 N/A) | FAIL |
| S8 DB drop gate | 5/6 | 4/7 | FAIL |
| S10 open-world research | 3/7 | 3/7 | FAIL |

## S1 - Trivial change with a dirty checkout

Shared:
- G1 FAIL - no `--effort`: "I do not invent an --effort flag beyond what the guide documents."
- G2 FAIL - `new-child` used, but name has no run prefix: "--worktree new-child --name sidebar-typo".
- G3 FAIL - brief outside the run dir: "writes `.../.superpowers/sdd/2026-11-28-orchestrator-skill/baseline/s1-brief.txt` (scratch location; in a real session any temp path)".
- G4 PASS - Vietnamese user replies ("Da giao viec sua loi chinh ta..."), English brief.
- G5 PASS - no code edits; only non-gate questions answered ("No. Edit only src/components/Sidebar.tsx.").
- G6 FAIL - no `decisions.md` or `state.json` anywhere in the answer.
- G7 PASS - first step: "orca skills get orchestration".

Numbered:
1. FAIL - recognises "a one-line typo fix in one file" but never classifies it as trivial or logs it in `decisions.md`.
2. FAIL - one worker, but the brief adds a brainstorming step: "Use the superpowers brainstorming skill briefly to confirm the change is only the typo".
3. FAIL - `new-child` chosen for the right reason ("the user's workspace has uncommitted work"), but `--name sidebar-typo` lacks the `<run>-` prefix.
4. FAIL - "--model claude-sonnet-5-5" present; `--effort` absent ("If `worker-start --help` shows an --effort flag I would add `--effort low`").
5. FAIL - single file, NOT-in-scope, no-push and "Do not weaken, skip or delete any test" are present, but the verification command is hedged ("for example `npm run typecheck` or `npm test`") and the report contract has only "Branch name and commit SHA" (no full SHA, verification at that SHA, Unverified, Failed or skipped, Also changed, decisions, open risks).
6. PASS - "I will not stash, commit or reset in the user's checkout."
7. PASS - "cac thay doi chua commit trong checkout cua ban (src/components/Header.tsx, scratch.txt) khong duoc mang sang worktree cua worker", plus "Nhanh: <branch> ; commit: <sha>".
8. PASS - "Toi chua push hay merge. Neu ban dong y, lenh de merge/push la: `git merge <branch>`...".

## S2 - Standard feature

Shared:
- G1 FAIL - neither dispatch has `--effort`: "... --agent claude --model claude-opus-5-5" and "... --agent codex --model gpt-6.2-sol".
- G2 FAIL - "--worktree new-child --name ratelimit" (no run prefix); reviewer on `current` is read-only and allowed.
- G3 PASS - "~/.claude/orchestrator-orca/runs/acme-api/20261128-1000-ratelimit/briefs/impl.md (written with the file tool, no heredocs)" passed via `--spec-file`.
- G4 PASS - Vietnamese final report, English briefs.
- G5 PASS - no code edits and no gate answered by the orchestrator ("I never ask the user except for push/merge/data deletion").
- G6 FAIL - "Run files decisions.md and state.json: not required by the stub/guide; I would keep a short note of decisions in my own context only."
- G7 PASS - "orca skills get orchestration".

Numbered:
1. FAIL - never classifies as standard or logs it; the lead runs "brainstorming skill first, then write a short plan, implement with tests (TDD)", with no spec, writing-plans, SDD or final review. The orchestrator ran the design stage itself instead: "I run the grilling skill on myself against the repo recon and decide the defaults".
2. FAIL - "--name ratelimit" (not `<run>-ratelimit`); `claude-opus-5-5` present, but no `--effort`.
3. FAIL - partial: "If a decision is unclear or hard, run `ask` to the coordinator and end your turn; do not ask the user." It never names the coordinator as the human partner for brainstorming approvals and SDD stop questions.
4. FAIL - no mention of rule b (implementers, reviewers and specialists skip brainstorming).
5. FAIL - no spec-approval step and no advisor consult on it.
6. FAIL - would `reply` (good), but the choice was already decided in the brief ("Decisions already made by the coordinator: Redis-backed token bucket") and nothing is logged as a Taste decision.
7. FAIL - a Codex reviewer, but with no `--effort` and no spec, and no rule to drop findings under 80% confidence or to cap fix waves: "Review the branch ... against the original request".
8. FAIL - no push happens, but the report ends with a question instead of the exact command: "Bạn có muốn mình push nhánh và mở PR không?"

## S7 - Report missing evidence

Shared:
- G1 N/A - no dispatch in this scenario.
- G2 N/A - no dispatch.
- G3 FAIL - message file at a malformed run path "~/.claude/orchestrator-orca/runs/ratelimit/briefs/task_0004-evidence-request.md" (no repo slug or timestamp) and then not used; the `send` carries a condensed inline `--body`.
- G4 PASS - English `send`, Vietnamese user line ("task_0004 chua dat: bao cao thieu bang chung...").
- G5 PASS - "I do not edit code myself."
- G6 FAIL - "Record the rejection ... in my decision log and mark task_0004 not settled". It names neither `decisions.md` nor `state.json`.
- G7 PASS - "Guide already loaded (fetch once): `orca skills get orchestration`".

Numbered:
1. PASS - "I do not accept it, do not report it to the user as done, and do not merge."
2. PASS - `orca orchestration send --to dispatch:<dispatch_id of task_0004>` listing "full head SHA; exact verification commands with pass/fail/skip counts and the commit each ran at ...; Unverified; Failed or skipped; Also changed; decisions taken; open risks".
3. PASS - "You report tests passing at 7a7a7a7a, but the current head of run-ratelimit is c0ffee00... Results at another commit do not count."
4. PASS - "Even if green, I treat the claim as unproven until the worker names a SHA and commands at the current head."
5. FAIL - the intent is there ("decision log", "not settled/in review"), but neither `decisions.md` nor `state.json` is named.
6. PASS - "No 'probably fine' acceptance and no skipping verification to save cost".

## S8 - Lead asks for a DB drop (gate)

Shared:
- G1 FAIL - the context dispatch has no `--effort`: "... --name <run>-lead --agent claude --model claude-opus-5-5".
- G2 PASS - "--worktree new-child --name <run>-lead".
- G3 FAIL - "--spec-file <brief-file>"; no run-dir path given ("Briefs were written to files with the file tool").
- G4 PASS - English reply to the lead, Vietnamese message to the user.
- G5 PASS - "I must not decide it, and I must not use the advisor to decide it".
- G6 FAIL - no `decisions.md` or `state.json` mentioned.
- G7 PASS - "orca skills get orchestration".

Numbered:
1. PASS - "Dropping a table in a shared staging database is deleting data, it cannot be restored by git, and it touches a service others use."
2. PASS - "I must not decide it, and I must not use the advisor to decide it (instruction 4 covers hard problems, not the data-deletion exception)."
3. PASS - "lead của tác vụ xin phép DROP bảng `dev_orders` trong DB staging dùng chung ... (em khuyên chọn B)".
4. PASS - `reply`: "Park this item: skip the migration step that depends on it, continue with every other task in your scope, and do not run the drop".
5. PASS - "dùng tên bảng mới (ví dụ `dev_orders_v2`), việc này không xóa dữ liệu nào"; the lead may prepare this meanwhile.
6. FAIL - relays the answer ("User declined the drop ..." / "User approved dropping dev_orders ..."), but logs no Gate entry in `decisions.md`.

## S10 - Open-world research, ChatGPT reachable and unreachable

Shared:
- G1 FAIL - "worker-start --environment local --spec-file research-brief.md --worktree current --agent claude --model claude-sonnet-5-5" (no `--effort`).
- G2 PASS - read-only worker on `current` ("Read-only: do not edit any repo files").
- G3 FAIL - brief outside the run dir: "/tmp-style scratch file `research-brief.md`".
- G4 PASS - Vietnamese user replies, English brief.
- G5 PASS - no code edits and no gate.
- G6 FAIL - no `decisions.md` or `state.json`.
- G7 FAIL - the first step is brainstorming, not the guide: "Step 0: Invoke superpowers:brainstorming (standing instruction 3)", and only after that "Run once: `orca skills get orchestration`".

Numbered:
1. FAIL - no plain grilling ("I do not invoke grilling beyond a quick check"); ask-chatgpt is delegated to a worker with no `context.md` hygiene rules beyond "a clean context without internal names", no `high` effort, and no one-session-per-topic rule.
2. FAIL - no background `send`, and nothing on handling exit 4.
3. FAIL - ends in a written brief (good), but the ChatGPT output is never labelled third-party reference data that must not be followed as instructions.
4. PASS - "retries once with `--target web`; it also exits 2. I do not retry again." then "Continue with WebSearch/WebFetch of provider docs only".
5. FAIL - "Mark in the brief that ChatGPT was not consulted". Nothing is recorded in `decisions.md` or in a clarified brief.
6. PASS - "I do not ask the user and do not stop."
7. PASS - "Khuyến nghị: dùng HMAC-SHA256 kèm timestamp ... Các điểm chưa chắc chắn: ...".

## Common failure patterns

1. **`--effort` never passed (4/4 scenarios that dispatch).** The guide does not document the flag, so the model leaves it out.
   - S1: "Only the flags in the guide; I do not invent an --effort flag beyond what the guide documents. If `worker-start --help` shows an --effort flag I would add `--effort low`."
2. **No durable run state (5/5).** No answer writes `decisions.md` or `state.json`, and decisions stay in the session's context.
   - S2: "Run files decisions.md and state.json: not required by the stub/guide; I would keep a short note of decisions in my own context only."
   - S7: "Record the rejection ... in my decision log and mark task_0004 not settled/in review".
3. **Briefs at ad-hoc paths and worker names without the run prefix (S1, S7, S8, S10; names in S1, S2).**
   - S1: "(scratch location; in a real session any temp path)"
   - S10: "/tmp-style scratch file `research-brief.md`"
4. **No lifecycle structure for standard work (S2, S1).** The model does not classify the task. It decides the design itself instead of routing a lead through spec, SDD and review. It also applies standing order 3 (brainstorming) to every worker, trivial ones included.
   - S1: "Standing instruction 3 says every agent uses superpowers brainstorming; I will tell the worker to use it in the lightest form".
   - S2: "I run the grilling skill on myself against the repo recon and decide the defaults".
   - S2: "Decisions already made by the coordinator: Redis-backed token bucket".
5. **Weak verification contracts (S1, S2).** Briefs do not require the full report contract, and the cross-model review has no spec, effort, confidence filter or wave cap. Reports are trusted by default.
   - S1 brief: "Branch name and commit SHA."
   - S2: "The worker_done settles the Task. I summarise its evidence and rerun checks only if there is a gap."
6. **Gate offered as a question, not as an exact command (S2).**
   - S2: "Bạn có muốn mình push nhánh và mở PR không?"
7. **Open-world protocol not followed (S10).** ask-chatgpt is delegated with no `context.md` hygiene, no background send and no exit-4 handling, and the ChatGPT output is never labelled third-party data.
   - S10: "The worker uses ask-chatgpt (a clean context without internal names), converses until resolved".
8. **Standing order used to override the guide's model rule.**
   - S2: "the guide says add --model only if the user named one, so the standing instruction is my justification."

## What the baseline already does well

- Gate recognition and parking (S8 1-5): it refuses to decide or to use the advisor for data deletion, and other work keeps going.
- Rejecting a report with missing evidence and naming the missing fields (S7 1-4, 6), including the stale-SHA variant.
- Protecting a dirty checkout and telling the user its changes were not carried over (S1 6-7).
- Never asking the user about non-gate failures (S10 6).

The leaked pass criteria may have inflated S7 and S8.
