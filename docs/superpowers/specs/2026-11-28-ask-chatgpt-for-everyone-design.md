# ask-chatgpt for everyone: design

Date: 2026-11-28. Status: decided by the agent (the owner delegated the decisions); not yet reviewed by the owner.

## Intent

Turn `ask-chatgpt` from a personal tool into one anyone can install and use from the coding agent they already have (Claude Code, Codex, Gemini CLI, Cursor, ...), on Windows and macOS, whatever language their ChatGPT UI is set to.

## Goals

- Works from any agent that can write a file and run a shell command, including agents whose shell calls are capped at about 10 minutes.
- Works in any ChatGPT UI language without code changes; an unknown language degrades to a clear, fixable error, never to a wrong action.
- One code base for both platforms and all agents.

## Non-goals (now)

- An MCP server. A reply can take 15-30 minutes, which does not fit a blocking tool call; revisit once the non-blocking flow has been used.
- Publishing to a skill registry or package index.
- Changing anything on the macOS path that cannot be tested here (see "macOS").

## Anti-goals

- Changing a user's account settings by mistake (e.g. reading the effort level from reply text).
- Pressing the wrong control because a label matched something else on screen.

## Findings that shaped the design

- Skill discovery: `~/.agents/skills` is read by Codex (documented user location) and by Gemini CLI (alias of `~/.gemini/skills`); Cursor reads `~/.claude/skills` and `~/.codex/skills` for compatibility. The existing installers (both link into `~/.claude/skills` and `~/.agents/skills`) already cover these four agents. Sources: developers.openai.com/codex/skills, geminicli.com/docs/cli/skills, cursor.com/docs/skills.
- UI Automation on Windows exposes no stable, language-free ids for ChatGPT's controls: AutomationIds are random React ids (`radix-_r_8a_`), and hashed CSS module names differ between the app and the web (`Button-BZrLNX` vs `Button-bP61lc`). Stable signals are library class names (`ProseMirror`, `cm-content`, `cm-line`), Tailwind utilities on the turn headings (`sr-only ... print:not-sr-only`), roles, and structure.
- The effort slider text is "<label>, N trên 5." in Vietnamese; only the digits are language-free.

## Approaches considered

1. **Label tables only, one per language, contributed by users.** Simple, but every new language fails until someone adds it.
2. **Structure first, labels as fallback** (chosen). Find the composer, the turn headings, the send/stop control, the reply boundary and the effort level by structure; keep the label tables (plus a user override file) for what has no structural signal, and for macOS, whose reader is label-based.
3. **Auto-calibration**: learn the labels from the screen on first use (e.g. the heading next to the text we just posted). Attractive, but more moving parts; partly folded into approach 2 (user vs assistant turns are told apart by order, not by label).

## Decisions

### Non-blocking send
- `send ... --no-wait` posts the prompt, records it, and returns at once with exit 0 and `{"ok": true, "posted": true, ...}`.
- `read SESSION --wait SECONDS` waits up to SECONDS (default 0) for the reply; if it is still unfinished it exits 4 with the partial reply, as today. Agents with a ~10-minute cap loop `read --wait 540`.
- The blocking `send` stays the default for agents that can run background commands.

### Language independence
- Labels move out of code into a merged table: built-in Vietnamese + English, plus an optional user file `<state folder>/labels.json` whose lists are prepended. `status` prints the file path.
- Effort level: matched by digits only, with one or two words between them (`N <word> 5` / `N out of 5`, so "5.5" in a model name never matches), and only inside an open menu.
- Windows structural fallbacks:
  - turn headings: headings whose class contains `print:not-sr-only` (or whose name matches a label); user and assistant turns alternate, the first is the user's;
  - composer: the `ProseMirror` edit (already);
  - the action button (send / stop / voice): the last button around the message box (the buttons of its nearest ancestor holding at least two; there is no reliable "form" role, since browsers translate LocalizedControlType, e.g. "biểu mẫu"). `send` refuses to run while a reply is generating or uncollected, so this fallback can never press Stop;
  - finished vs generating: a reply is finished once its toolbar, the trailing run of buttons after it, has appeared; with known labels the copy button marks the toolbar's start;
  - model picker: the last button around the message box that opens a menu (ExpandCollapse);
  - Work tab: the second toggle of a group made of exactly two toggles (toggle state, not role names);
  - table rows: nodes whose children are all cells; code blocks: a button row above a CodeMirror editor.
- Errors that still depend on a label name the label key and point at `labels.json`.

### Agents without skill support
- README gets a short paste-in block (what the tool is, the command, the 8 steps in brief) for agents that only take instructions.

### macOS
- Shares the label table and override file and the `--no-wait` / `read --wait` flow (pure Python).
- No structural fallbacks on macOS (axchat.swift is label-based and cannot be run here). A short checklist in `status.md` lists what to run on a Mac.

## Left to the builder

- Exact JSON shapes of `--no-wait` output and `labels.json` (documented in SKILL.md).
- Probe the composer form during generation before writing the "generating" rule.
