#!/usr/bin/env python3
"""Drive ChatGPT (desktop app or chatgpt.com in a browser) on macOS or Windows,
one chat per session. Works from any agent that can run a shell command.
macOS: actions go through `orca computer`; reading goes through axchat.swift
(macOS accessibility API, no size limit).
Windows: reading and actions go through uiachat.ps1 (UI Automation, driven by
winui.py); orca is not needed.

Subcommands:
  status                       Show which targets are reachable; print JSON.
  new [SLUG] [--target T]      Open a fresh chat and a session folder; print
                               JSON with "session". T: app | web | auto
                               (default auto: the app if usable, else web).
  send SESSION [--file F] [--timeout S] [--effort high|deep|keep] [--no-wait]
                               Send the prompt (file F, else stdin) into the
                               session's chat, wait, print the reply text.
                               Appends both sides to SESSION/transcript.md.
                               --effort sets ChatGPT's reasoning slider first:
                               high = "Cao" (default), deep = "Chuyên sâu"
                               (timeout defaults to 30 min), keep = untouched.
                               `close` restores the user's original level.
                               --no-wait posts the prompt and returns at once;
                               collect the reply with `read SESSION --wait S`.
  read [SESSION] [--wait S]    Print the latest reply. With SESSION, verify it
                               is that session's chat and log it to the
                               transcript once (after --no-wait or an exit-4
                               failure). --wait S waits up to S seconds for an
                               unfinished reply; exit 4 means "not yet, rerun".
  close SESSION                Finish a session: close its browser window
                               (web) or release the app for other sessions.

Exit codes: 0 ok, 2 precondition failed (app/browser/window/login/mode),
3 not sent (nothing was posted, or the chat no longer matches the session),
4 the prompt was posted but its reply was not collected (never re-send; use
`read SESSION` later), 5 prompt refused (looks like it contains a secret).

Environment: ASK_CHATGPT_TARGET (app|web|auto), ASK_CHATGPT_BROWSER
(macOS: safari|chrome, default safari; Windows: chrome|edge, default chrome when
installed), ASK_CHATGPT_FLASH=0 to forbid flashing, ASK_CHATGPT_HOME to move the
state folder (default ~/.ask-chatgpt; an existing ~/.claude/ask-chatgpt is kept).

Why the "flash": Chromium/WebKit throttle a ChatGPT window while it is hidden
or on another Space, so background clicks queue and streaming replies stall.
Bringing that window forward for ~0.3 s and handing focus back flushes them.
"""
import json
import os
import re
import subprocess
import sys
import time

IS_WIN = sys.platform == "win32"
if IS_WIN:
    import msvcrt
    import winui
else:
    import fcntl

for _stream in (sys.stdin, sys.stdout, sys.stderr):  # Windows consoles default to a code page
    try:
        _stream.reconfigure(encoding="utf-8")
    except (AttributeError, ValueError):
        pass


def _home_dir():
    if os.environ.get("ASK_CHATGPT_HOME"):
        path = os.path.expanduser(os.environ["ASK_CHATGPT_HOME"])
    else:  # agent-neutral default; keep the folder of earlier, Claude-only installs
        legacy = os.path.expanduser("~/.claude/ask-chatgpt")
        path = legacy if os.path.isdir(legacy) else os.path.expanduser("~/.ask-chatgpt")
    return os.path.abspath(path).replace(os.sep, "/")  # forward slashes survive every shell


HOME_DIR = _home_dir()
APP_OWNER = HOME_DIR + "/app-owner.json"  # which session holds the app
OWNER_TTL = 1800  # an app session idle this long (s) no longer blocks others
POSTED = False  # set once a prompt has been posted; any later failure is exit 4
SESSIONS = HOME_DIR + "/sessions"
FLASH = os.environ.get("ASK_CHATGPT_FLASH", "1") != "0"
DEFAULT_TIMEOUT = 900  # long, source-heavy replies can take many minutes

APP_BUNDLE = "ChatGPT" if IS_WIN else "com.openai.codex"  # the ChatGPT app (shared with Codex)
BROWSERS_WIN = {  # Windows: process name and the exe's App Paths entry
    "chrome": {"bundle": "chrome", "name": "Google Chrome", "exe": "chrome.exe"},
    "edge": {"bundle": "msedge", "name": "Microsoft Edge", "exe": "msedge.exe"},
}
BROWSERS = {
    "safari": {"bundle": "com.apple.Safari", "name": "Safari",
               "open": 'tell application "Safari" to make new document with properties '
                       '{URL:"https://chatgpt.com/"}'},
    "chrome": {"bundle": "com.google.Chrome", "name": "Google Chrome",
               "open": 'tell application "Google Chrome" to set URL of active tab of '
                       '(make new window) to "https://chatgpt.com/"'},
}

# UI labels. Vietnamese ones are verified against the app and chatgpt.com;
# English ones are best guesses. Extend when the UI language or wording changes.
L = {
    "you_said": ["Bạn đã nói:", "You said:"],
    "gpt_said": ["ChatGPT đã nói:", "ChatGPT said:"],
    "send": ["Gửi", "Send prompt", "Send"],
    "stop": ["Ngừng", "Dừng", "Stop", "Stop streaming", "Stop generating"],
    "voice": ["Bắt đầu Giọng nói", "Start voice", "Start Voice"],
    "new_chat": ["Trò chuyện mới", "New chat"],
    "copy": ["Sao chép", "Copy"],
    "mode_chatgpt": ["chế độ hiện tại: ChatGPT", "current mode: ChatGPT"],
    "work_tab_on": ["toggle button Công việc, Value: 1", "toggle button Work, Value: 1"],
    "login": ["Đăng nhập", "Log in"],
    "ui_noise": ["Tùy chọn biểu đồ", "Chart options", "Đánh giá câu trả lời", "Hành động khác"],
    # Model picker (a pop-up button) and the effort slider inside its menu, which
    # reads e.g. "Cao, 3 trên 5." Verified in Vietnamese only; English is a guess.
    "model_picker": ["Chọn mô hình ChatGPT", "Choose ChatGPT model", "Model selector"],
    "effort_re": r"(\d) (?:trên|of|out of) 5\b",
    # Windows only: the message box's placeholder name.
    "composer": ["Hỏi ChatGPT", "Ask ChatGPT", "Hỏi bất kỳ điều gì", "Ask anything"],
}

NO_DESKTOP = ("This shell cannot see the user's desktop (no windows are visible), so ChatGPT "
              "cannot be driven from it. The agent is probably running commands in a sandbox or "
              "as another user: run chatgpt.py outside the sandbox, in the user's own session "
              "(e.g. Codex: --sandbox danger-full-access, if the user agrees).")

# Users add their own UI language without touching code: LABELS_FILE holds
# {"<key>": ["label", ...]} for any key above; its labels are tried first.
# On Windows most steps also work by page structure when no label matches.
LABELS_FILE = HOME_DIR + "/labels.json"


def _load_labels():
    if os.environ.get("ASK_CHATGPT_BUILTIN_LABELS") == "0":  # testing: act as an unknown language
        for key, val in L.items():
            if isinstance(val, list):
                L[key] = []
    try:
        with open(LABELS_FILE, encoding="utf-8-sig") as f:
            extra = json.load(f)
    except FileNotFoundError:
        return
    except (OSError, ValueError) as e:
        print(f"[labels.json ignored: {e}]", file=sys.stderr)
        return
    for key, val in extra.items():
        if isinstance(L.get(key), list) and isinstance(val, list):
            L[key] = [str(v) for v in val] + L[key]
        elif isinstance(L.get(key), str) and isinstance(val, str):
            L[key] = val


def label_hint(key):
    return (f" If your ChatGPT is in another language, add its name for this control to "
            f"{LABELS_FILE} as {{\"{key}\": [\"...\"]}}.")


_load_labels()

# Effort slider positions (Vietnamese UI): 1 Tức thì, 2 Vừa, 3 Cao, 4 Chuyên sâu, 5 Pro.
# Matched by number, not by label. Pro (5) is deliberately never selected.
EFFORT_LEVELS = {"high": 3, "deep": 4}
DEEP_TIMEOUT = 1800  # deep replies think longer

SECRET_PATTERNS = [
    r"sk-[A-Za-z0-9_-]{20,}", r"ghp_[A-Za-z0-9]{30,}", r"xox[abp]-[A-Za-z0-9-]{10,}",
    r"AKIA[0-9A-Z]{16}", r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    r"eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.",
]


class Fail(Exception):
    def __init__(self, code, msg):
        super().__init__(msg)
        self.code = code


def norm(s):
    return re.sub(r"\s+", " ", s or "").strip()


def same_msg(a, b):
    a, b = norm(a), norm(b)
    n = min(len(a), len(b), 200)
    return n > 0 and a[:n] == b[:n]


# ---------------------------------------------------------------- target
class Target:
    """Where the chat lives: the desktop app, or a browser window on chatgpt.com."""

    def __init__(self, kind, bundle, window=None):
        self.kind, self.bundle, self.window = kind, bundle, window
        self.pid, self.frame, self.win_title = None, None, ""
        self._tree, self._tree_at = None, 0.0  # Windows: last UIA dump, reused briefly

    def tree(self, max_age=0.0):
        """Windows: the window's UI Automation tree (winui.Node)."""
        if self._tree is None or time.time() - self._tree_at > max_age:
            try:
                self._tree = winui.dump(self.window)
            except winui.UIAError as e:
                raise Fail(2, f"Could not read the ChatGPT window via UI Automation: {e}")
            self._tree_at = time.time()
        return self._tree

    def uia(self, op, **kw):
        """Windows: run one uiachat.ps1 action on this window."""
        self._tree = None  # an action changes the window
        try:
            return winui.run(op, hwnd=self.window, **kw)
        except winui.UIAError as e:
            return {"ok": False, "error": str(e)}

    def orca(self, *args, stdin=None):
        cmd = ["orca", "computer", *args, "--app", self.bundle, "--json"]
        if args[0] != "list-windows":
            cmd.append("--no-screenshot")
            if self.window is not None:
                cmd += ["--window-id", str(self.window)]
        p = subprocess.run(cmd, input=stdin, capture_output=True, text=True)
        try:
            return json.loads(p.stdout)
        except json.JSONDecodeError:
            raise Fail(2, f"orca returned non-JSON: {p.stdout[:300]} {p.stderr[:300]}")

    def windows(self):
        if IS_WIN:
            try:
                r = winui.run("windows", procs=[self.bundle])
            except winui.UIAError as e:
                raise Fail(2, f"{self.kind} not reachable: {e}")
            if not r.get("ok"):
                raise Fail(2, f"{self.kind} not reachable: {r.get('error')}")
            if not r.get("desktop_windows"):
                raise Fail(2, NO_DESKTOP)
            wins = [w for w in r["windows"] if not w["minimized"]]
            if wins:
                self.pid = wins[0]["pid"]
            return [{"id": w["hwnd"], "x": w["x"], "y": w["y"], "width": w["w"], "height": w["h"],
                     "title": w["title"]} for w in wins]
        r = self.orca("list-windows")
        if not r.get("ok"):
            raise Fail(2, f"{self.kind} not reachable: {r.get('error')}")
        self.pid = r["result"]["app"].get("pid")
        return [w for w in r["result"]["windows"] if not w.get("isMinimized")]

    def attach(self):
        """Confirm the window still exists; refresh pid, frame and title."""
        for w in self.windows():
            if w["id"] == self.window:
                self.frame = [w["x"], w["y"], w["width"], w["height"]]
                self.win_title = w.get("title") or ""
                return w
        raise Fail(3, "This session's ChatGPT window is gone (closed, or the app restarted). "
                      "Nothing was sent. Start over with `new`, restating the context.")


def app_owner():
    try:
        with open(APP_OWNER, encoding="utf-8") as f:
            owner = json.load(f)
    except (OSError, ValueError):
        return None
    if time.time() - owner.get("at", 0) > OWNER_TTL or \
            not os.path.exists(os.path.join(owner.get("session", ""), "state.json")):
        return None
    return owner


def claim_app(session):
    with open(APP_OWNER, "w", encoding="utf-8") as f:
        json.dump({"session": session, "at": time.time()}, f)


def release_app(session):
    owner = app_owner()
    if owner and owner["session"] == session:
        os.remove(APP_OWNER)


def app_target():
    t = Target("app", APP_BUNDLE)
    wins = t.windows()
    if not wins:
        raise Fail(2, "The ChatGPT app has no readable window. Ask the user to open it and show "
                      "its window once (switch to its Space), then retry; or use --target web.")
    t.window = wins[0]["id"]
    t.attach()
    return t


def win_exe(exe):
    """Windows: a browser's full path from its App Paths registry entry."""
    import winreg
    for hive in (winreg.HKEY_CURRENT_USER, winreg.HKEY_LOCAL_MACHINE):
        try:
            with winreg.OpenKey(hive, rf"SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\{exe}") as k:
                path = winreg.QueryValue(k, None)
                if path and os.path.exists(path.strip('"')):
                    return path.strip('"')
        except OSError:
            continue
    return None


def browser_conf():
    if IS_WIN:
        name = os.environ.get("ASK_CHATGPT_BROWSER", "").lower() or \
            ("chrome" if win_exe("chrome.exe") else "edge")
        if name not in BROWSERS_WIN:
            raise Fail(2, f"Unknown ASK_CHATGPT_BROWSER={name}; on Windows use chrome or edge.")
        return BROWSERS_WIN[name]
    name = os.environ.get("ASK_CHATGPT_BROWSER", "safari").lower()
    if name not in BROWSERS:
        raise Fail(2, f"Unknown ASK_CHATGPT_BROWSER={name}; use safari or chrome.")
    return BROWSERS[name]


# ---------------------------------------------------------------- reading (AX)
AX_SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "axchat.swift")
AX_BIN = os.path.join(HOME_DIR, "bin", "axchat")


def ax(t, mode, text=None):
    """Run axchat on the session's window: 'state' -> dict, 'reply' -> str|None,
    'set_composer' -> bool."""
    if IS_WIN:
        return ax_win(t, mode, text)
    if not (os.path.exists(AX_BIN) and os.path.getmtime(AX_BIN) >= os.path.getmtime(AX_SRC)):
        os.makedirs(os.path.dirname(AX_BIN), exist_ok=True)
        p = subprocess.run(["swiftc", "-O", AX_SRC, "-o", AX_BIN], capture_output=True, text=True)
        if p.returncode != 0:
            raise Fail(2, f"Could not compile axchat.swift (needs Xcode command line tools): "
                          f"{p.stderr[-400:]}")
    t.attach()  # the title changes once ChatGPT names the chat
    cfg = {"mode": mode, "text": text, "window": t.window, "pid": t.pid, "frame": t.frame, "title": t.win_title,
           "labels": {"gpt_said": L["gpt_said"], "you_said": L["you_said"], "copy": L["copy"],
                      "stop": L["stop"], "voice": L["voice"], "send": L["send"],
                      "new_chat": L["new_chat"], "ignore": L["ui_noise"]}}
    try:
        p = subprocess.run([AX_BIN], input=json.dumps(cfg), capture_output=True, text=True,
                           timeout=90)
    except subprocess.TimeoutExpired:
        raise Fail(2, "Reading the ChatGPT window timed out (app busy or screen locked).")
    if mode == "set_composer":
        return p.returncode == 0
    if p.returncode == 3:
        raise Fail(2, f"Cannot single out the session's window: {p.stderr.strip()}")
    if mode == "state":
        if p.returncode != 0:
            raise Fail(2, f"Could not read the ChatGPT window via accessibility: {p.stderr[-300:]}")
        try:
            return json.loads(p.stdout)
        except json.JSONDecodeError:
            raise Fail(2, f"Unreadable accessibility state: {p.stdout[:200]}")
    if p.returncode != 0 or not p.stdout.strip():
        return None
    return re.sub(r"[?&]utm_source=chatgpt\.com", "", p.stdout.strip())


def ax_win(t, mode, text=None):
    """Windows counterpart of axchat, over the UI Automation tree."""
    t.attach()
    if mode == "set_composer":
        return bool(t.uia("set_text", text=text).get("ok"))
    root = t.tree(max_age=0.3)  # `state` and `reply` in the same poll share one dump
    title = winui.find_document(root).name
    if title:
        t.win_title = title  # the page title is the chat title
    if mode == "state":
        return winui.state(root, L)
    reply = winui.reply(root, L)
    return re.sub(r"[?&]utm_source=chatgpt\.com", "", reply) if reply else None


# ---------------------------------------------------------------- acting (orca)
def tree_text(t, element=None):
    if IS_WIN:
        return winui.tree_text(winui.find_document(t.tree(max_age=1.0))), False
    args = ["get-app-state"] + (["--element-index", element] if element else [])
    r = t.orca(*args)
    if not r.get("ok"):
        err = r.get("error", {})
        raise Fail(2, f"cannot read the ChatGPT window: {err.get('code')}: {err.get('message')}")
    snap = r["result"]["snapshot"]
    return snap["treeText"], snap.get("truncation", {}).get("truncated", False)


def click(t, target):
    """Click a control ('send' | 'new_chat') at the window-local centre that the
    accessibility API reports; orca's own tree stops at 1200 nodes. On Windows
    the button is pressed through UI Automation instead, with no foreground."""
    if IS_WIN:
        for _ in range(3):
            # send: the last match (the composer's, below any sidebar chat named
            # "Send"); new chat: the first (the sidebar's top button)
            which = "last" if target == "send" else "first"
            # unknown UI language: send is the last button of the composer's form
            if t.uia("invoke", names=L[target], which=which,
                     form_last=(target == "send")).get("ok"):
                return True
            time.sleep(0.3)
        return False
    for _ in range(3):
        pos = ax(t, "state")["targets"].get(target)
        if not pos:
            return False
        r = t.orca("click", "--x", str(int(pos[0])), "--y", str(int(pos[1])))
        if r.get("ok"):
            return True
        time.sleep(0.3)
    return False


def check_ready(t, state):
    """Fail early when the chat UI is not in plain chat mode."""
    top, _ = tree_text(t)  # sidebar and tabs sit at the top, never cut off
    if t.kind == "app" and not any(lab in top for lab in L["mode_chatgpt"]):
        raise Fail(2, "The ChatGPT app is not in ChatGPT mode (it may be in Codex mode), or its "
                      "UI language is not known. Ask the user to switch it to ChatGPT, or use "
                      "--target web; do not change it." + label_hint("mode_chatgpt"))
    if any(lab in top for lab in L["work_tab_on"]) or state.get("work_tab"):
        raise Fail(2, "ChatGPT's 'Work' tab is selected instead of 'Chat'. Ask the user to switch "
                      "back to Chat; do not change it yourself.")
    if state["composer"] is None:
        if any(f"button {lab}" in top for lab in L["login"]):
            raise Fail(2, "ChatGPT shows a login screen. Ask the user to log in to chatgpt.com "
                          "in that browser, then retry.")
        raise Fail(2, "ChatGPT's message box was not found (page still loading or UI changed).")


# ---------------------------------------------------------------- focus
def frontmost():
    """The app (macOS bundle id) or window (Windows handle) the user has in front."""
    if IS_WIN:
        try:
            return winui.run("foreground").get("hwnd") or ""
        except winui.UIAError:
            return ""
    return subprocess.run(
        ["osascript", "-e", 'tell application "System Events" to get bundle identifier of '
                            'first application process whose frontmost is true'],
        capture_output=True, text=True).stdout.strip()


def is_target(front, t):
    return front == (t.window if IS_WIN else t.bundle)


def refocus(front):
    if IS_WIN:
        try:
            winui.run("activate", hwnd=front)
        except winui.UIAError:
            pass
        return
    subprocess.run(["osascript", "-e", f'tell application id "{front}" to activate'],
                   capture_output=True)


def flash(t):
    """Bring the session's window forward for a moment, then give focus back."""
    if not FLASH:
        return
    front = frontmost()
    if not front or is_target(front, t):
        return  # unknown front app: never strand ChatGPT in front
    if IS_WIN:
        t.uia("activate")
    else:
        t.orca("get-app-state", "--restore-window", "--query", "zzzz-no-match")
    time.sleep(0.3)
    refocus(front)


# ---------------------------------------------------------------- reasoning effort
def full_tree(t):
    """Accessibility tree with a high node cap: an open menu is appended at the end
    of the tree, where a long chat would otherwise cut it off."""
    r = t.orca("get-app-state", "--max-elements", "5000")
    if not r.get("ok"):
        raise Fail(2, f"cannot read the ChatGPT window: {r.get('error')}")
    return r["result"]["snapshot"]["treeText"]


def effort_level(tree):
    m = re.search(L["effort_re"], tree)
    return int(m.group(1)) if m else None


def set_effort(t, want):
    """Set the model picker's effort slider to position `want` (1-5) and return the
    previous position. Opens the picker menu, which needs the window in front and
    the keyboard for a moment (orca refuses it otherwise); the menu is always closed
    again, and the caller gives focus back."""
    if IS_WIN:
        return set_effort_win(t, want)
    tree = full_tree(t)
    picker = "|".join(re.escape(lab) for lab in L["model_picker"])
    m = re.search(rf"^\s*(\d+) pop up button(?: \(expanded\))? (?:{picker})\s*$", tree, re.M)
    if not m:
        raise Fail(2, "model picker not found (UI changed, or a different language)")
    r = t.orca("click", "--element-index", m.group(1), "--restore-window")
    if not r.get("ok"):
        raise Fail(2, f"could not open the model picker: {r.get('error')}")
    try:
        cur = None
        for _ in range(6):  # the menu takes a moment to appear
            time.sleep(0.5)
            cur = effort_level(full_tree(t))
            if cur is not None:
                break
        if cur is None:
            raise Fail(2, "effort slider not found in the model menu")
        key = "Right" if want > cur else "Left"
        for _ in range(abs(want - cur)):
            t.orca("press-key", "--key", key)
            time.sleep(0.5)
        now = effort_level(full_tree(t))
        if now != want:
            raise Fail(2, f"effort slider is at {now}, wanted {want}")
        return cur
    finally:
        for _ in range(2):  # close the menu without choosing anything else
            t.orca("press-key", "--key", "Escape")
            time.sleep(0.5)
            if "(expanded)" not in full_tree(t):
                break


def set_effort_win(t, want):
    """Windows: open the picker through UI Automation (Electron brings the window
    forward for it), then post Left/Right to the focused slider."""
    def view():
        return winui.state(t.tree(), L)

    r = {}
    for _ in range(3):  # Chromium can refuse right after a page change; retry briefly
        r = t.uia("expand", names=L["model_picker"], keep_front=True,  # caller refocuses
                  form_menu=True)  # unknown language: the composer's last menu button
        if r.get("ok") or view()["menu_open"]:
            break
        time.sleep(1.0)
    else:
        raise Fail(2, f"model picker not found or not opened ({r.get('error')})"
                      + label_hint("model_picker"))
    try:
        cur = None
        for _ in range(6):  # the menu takes a moment to appear
            time.sleep(0.5)
            cur = view()["effort"]
            if cur is not None:
                break
        if cur is None:
            raise Fail(2, "effort slider not found in the model menu")
        key = "Right" if want > cur else "Left"
        for _ in range(abs(want - cur)):
            t.uia("key", vk=winui.VK[key])
            time.sleep(0.5)
        now = view()["effort"]
        if now != want:
            raise Fail(2, f"effort slider is at {now}, wanted {want}")
        return cur
    finally:
        for _ in range(3):  # close the menu without choosing anything else
            t.uia("key", vk=winui.VK["Escape"])
            time.sleep(0.5)
            if not view()["menu_open"]:
                break


def apply_effort(session, state, t, effort):
    """Best effort: a failure warns on stderr and the prompt goes out at whatever
    level ChatGPT is on. The first change records the user's level so `close` can
    put it back; the setting belongs to the account, not to this chat."""
    if effort == "keep":
        return
    want = EFFORT_LEVELS[effort]
    front = frontmost() if FLASH else ""
    try:
        prev = set_effort(t, want)
    except Fail as e:
        print(f"[reasoning effort not set: {e}; sending at ChatGPT's current level]",
              file=sys.stderr)
        return
    finally:
        if front and not is_target(front, t):
            refocus(front)
    if prev != want:
        state.setdefault("effort_orig", prev)
    state["effort"] = want
    save_state(session, state)


# ---------------------------------------------------------------- sessions
def load_session(session):
    path = os.path.join(session, "state.json")
    if not os.path.exists(path):
        raise Fail(3, f"Not a session folder (no state.json): {session}. Run `new` first.")
    with open(path, encoding="utf-8") as f:
        state = json.load(f)
    return state, Target(state["target"], state["bundle"], state["window"])


def save_state(session, state):
    with open(os.path.join(session, "state.json"), "w", encoding="utf-8") as f:
        json.dump(state, f, ensure_ascii=False, indent=2)


def matches_session(view, state):
    visible = view["user_turns"]
    return len(visible) == len(state["turns"]) and \
        all(same_msg(a, b) for a, b in zip(visible, state["turns"]))


def append_transcript(session, title, prompt, reply):
    try:
        with open(os.path.join(session, "transcript.md"), "a", encoding="utf-8") as f:
            if f.tell() == 0:
                f.write(f"# ChatGPT transcript\n\nChat title: {title}\n\n")
            # fence the prompt so a context file's own headings don't clash
            f.write(f"## Agent asked ({time.strftime('%Y-%m-%d %H:%M')})\n\n"
                    f"````markdown\n{prompt.strip()}\n````\n\n"
                    f"## ChatGPT answered\n\n{reply}\n\n")
    except OSError as e:
        print(f"[transcript not written: {e}]", file=sys.stderr)


# ---------------------------------------------------------------- commands
def cmd_status():
    out = {"ok": True, "platform": sys.platform, "flash_enabled": FLASH, "home": HOME_DIR,
           "labels_file": LABELS_FILE, "labels_file_exists": os.path.exists(LABELS_FILE)}
    try:
        t = app_target()
        top, _ = tree_text(t)
        out["app"] = {"window": t.window, "title": t.win_title,
                      "chatgpt_mode": any(lab in top for lab in L["mode_chatgpt"])}
    except Fail as e:
        out["app"] = {"error": str(e)}
    b = browser_conf()
    out["web"] = {"browser": b["name"],
                  "installed": bool(win_exe(b["exe"])) if IS_WIN
                  else os.path.exists(f"/Applications/{b['name']}.app")}
    return out


def new_app_chat():
    owner = app_owner()
    if owner:
        raise Fail(3, f"The ChatGPT app is in use by session {owner['session']} (until it runs "
                      f"`close`, or {OWNER_TTL // 60} min idle). Use --target web.")
    t = app_target()
    top, _ = tree_text(t)
    if not any(lab in top for lab in L["mode_chatgpt"]):
        check_ready(t, {"composer": ""})  # raises the mode error
    for _ in range(3):
        if not click(t, "new_chat"):
            raise Fail(2, "New-chat button not found in the app." + label_hint("new_chat"))
        for _ in range(6):
            view = ax(t, "state")
            if not view["user_turns"] and view["composer"] is not None:
                check_ready(t, view)
                return t
            time.sleep(0.5)
        flash(t)
    raise Fail(3, "Could not open an empty new chat in the app.")


def new_web_chat():
    b = browser_conf()
    t = Target("web", b["bundle"])
    before = set()
    try:
        before = {w["id"] for w in t.windows()}
    except Fail:
        pass  # browser not running yet; opening the page launches it
    front = ""
    if IS_WIN:
        exe = win_exe(b["exe"])
        if not exe:
            raise Fail(2, f"{b['name']} is not installed; set ASK_CHATGPT_BROWSER to chrome or edge.")
        front = frontmost() if FLASH else ""
        subprocess.Popen([exe, "--new-window", "https://chatgpt.com/"],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        p = subprocess.run(["osascript", "-e", b["open"]], capture_output=True, text=True)
        if p.returncode != 0:
            raise Fail(2, f"Could not open chatgpt.com in {b['name']}: {p.stderr.strip()}")
    for _ in range(40):
        new = [w for w in t.windows() if w["id"] not in before]
        if new:
            t.window = new[0]["id"]
            break
        time.sleep(0.5)
    else:
        raise Fail(2, f"No new {b['name']} window appeared for chatgpt.com.")
    try:
        view = {"composer": None}
        for i in range(30):  # wait for the page to load
            try:
                view = ax(t, "state")
                top, _ = tree_text(t)
            except Fail:
                if not IS_WIN or i == 29:
                    raise
                time.sleep(1.0)  # Windows: the page's accessibility tree is not built yet
                continue
            if view["composer"] is not None or any(f"button {lab}" in top for lab in L["login"]):
                break
            time.sleep(1.0)
        check_ready(t, view)
    except Fail:
        close_window(t)  # don't leave a stray window behind
        raise
    finally:
        # The new window opens in front; Chrome does not finish loading the page
        # behind other windows, so hand focus back only once it is ready.
        if front and not is_target(front, t):
            refocus(front)
    return t


def close_window(t):
    """Close a browser window this skill opened, via its close button."""
    if IS_WIN:
        t.uia("close")
        return
    try:
        text, _ = tree_text(t)
    except Fail:
        return
    for line in text.splitlines():
        m = re.match(r"\s*(\d+) close button$", line)
        if m:
            t.orca("click", "--element-index", m.group(1))
            return


def cmd_new(slug, target):
    target = (target or os.environ.get("ASK_CHATGPT_TARGET") or "auto").lower()
    if target == "app":
        t = new_app_chat()
    elif target == "web":
        t = new_web_chat()
    elif target == "auto":
        try:
            t = new_app_chat()
        except Fail as e:
            print(f"[app unavailable ({e}); using chatgpt.com]", file=sys.stderr)
            t = new_web_chat()
    else:
        raise Fail(2, f"Unknown target {target}; use app, web or auto.")
    slug = re.sub(r"[^a-z0-9-]+", "-", (slug or "chat").lower()).strip("-")[:40] or "chat"
    session = f"{SESSIONS}/{time.strftime('%Y%m%d-%H%M%S')}-{slug}"
    os.makedirs(session, exist_ok=True)
    save_state(session, {"target": t.kind, "bundle": t.bundle, "window": t.window,
                         "turns": [], "logged": 0, "title": None})
    if t.kind == "app":
        claim_app(session)
    return {"ok": True, "session": session, "target": t.kind}


def cmd_close(session):
    state, t = load_session(session)
    out = {"ok": True}
    orig = state.get("effort_orig")
    if orig is not None and state.get("effort") != orig:
        front = frontmost() if FLASH else ""
        try:  # put the user's own reasoning level back before the window goes away
            t.attach()
            set_effort(t, orig)
            state["effort"] = orig
        except Fail as e:
            out["warning"] = f"reasoning effort not restored to {orig} of 5: {e}"
        finally:
            if front and not is_target(front, t):
                refocus(front)
    if t.kind == "web":
        try:
            t.attach()
            close_window(t)
        except Fail:
            pass  # already gone
    else:
        release_app(session)
    state["closed"] = True
    save_state(session, state)
    return out


def cmd_send(session, prompt, timeout, effort="high", wait=True):
    if not prompt.strip():
        raise Fail(3, "Empty prompt.")
    for pat in SECRET_PATTERNS:
        if re.search(pat, prompt):
            raise Fail(5, "Prompt looks like it contains a secret/token; refusing to send.")
    state, t = load_session(session)
    if state.get("closed"):
        raise Fail(3, "This session is closed. Start a new one with `new`.")
    if t.kind == "app":
        owner = app_owner()
        if owner and owner["session"] != session:
            raise Fail(3, f"The ChatGPT app is now used by session {owner['session']}. "
                          "Nothing was sent. Start over with `new --target web`.")
        claim_app(session)
    if state.get("logged", 0) < len(state["turns"]):
        raise Fail(3, "The previous reply in this session was not collected yet. Nothing was "
                      f"sent. Run `read {session} --wait 240` first.")
    view = ax(t, "state")
    check_ready(t, view)
    if view["generating"]:  # never type over a reply in progress (or press its Stop button)
        raise Fail(3, "ChatGPT is still writing a reply in this chat. Nothing was sent. "
                      f"Run `read {session} --wait 240`, then send again.")

    # 0. the window must still show this session's chat
    if not matches_session(view, state):
        raise Fail(3, "The ChatGPT window no longer shows this session's chat (another chat is "
                      "open, or someone else used it). Nothing was sent. Start over with `new`, "
                      "restating the context the new chat needs.")

    # 0b. reasoning effort (opens a menu, so do it before typing into the composer)
    apply_effort(session, state, t, effort)

    # 1. put text into the composer and read it back
    for _ in range(3):
        ax(t, "set_composer", prompt)
        if norm(ax(t, "state")["composer"]) == norm(prompt):
            break
        time.sleep(0.4)
    else:
        raise Fail(3, "Could not place the prompt in the composer.")

    # 2. press send; flush the queued click by flashing the window
    n_before = len(state["turns"])
    if not click(t, "send"):
        raise Fail(3, "Send button not found after filling the composer.")
    for i in range(10):
        time.sleep(0.6)
        turns = ax(t, "state")["user_turns"]
        if len(turns) > n_before:
            break
        if i in (1, 5):
            flash(t)
    else:
        raise Fail(3, "Prompt was not posted (the ChatGPT window may need to be visible).")
    global POSTED
    POSTED = True
    state["turns"].append(turns[-1])
    state["pending_prompt"] = prompt  # logged with its reply, by this send or a later read
    save_state(session, state)
    if not same_msg(turns[-1], prompt):
        print(json.dumps({"warning": "posted message differs from the prompt",
                          "posted": turns[-1][:300]}, ensure_ascii=False), file=sys.stderr)
    if not wait:  # agents whose shell calls are capped collect the reply with `read --wait`
        print(json.dumps({"ok": True, "posted": True, "session": session,
                          "next": f"read {session} --wait 240"}, ensure_ascii=False))
        return

    # 3. wait for the reply
    reply = wait_reply(t, state, timeout)
    state["title"] = t.win_title
    state["logged"] = len(state["turns"])
    state.pop("pending_prompt", None)
    save_state(session, state)
    print(reply)
    print(f"\n[chat title: {t.win_title} | session: {session}]")
    append_transcript(session, t.win_title, prompt, reply)


def wait_reply(t, state, timeout):
    """Wait until the reply to the last posted turn is complete.
    Flash only when nothing changes, backing off 8 s -> 16 s -> 30 s."""
    t0 = time.time()
    last, stable, last_change, last_flash, gap = None, 0, t0, t0, 8
    reply, idle = None, 0
    while time.time() - t0 < timeout:
        view = ax(t, "state")
        if view["replies"] >= len(state["turns"]):
            reply = ax(t, "reply")
        if reply != last:
            last, stable, last_change, gap = reply, 0, time.time(), 8
        else:
            stable += 1
        # Finished = no stop button, reply present, and either the text is
        # stable or the UI has sat idle for 4 polls (interactive widgets in a
        # reply can keep its text from ever being byte-identical).
        idle = idle + 1 if (reply and not view["generating"] and view["done_ui"]) else 0
        if idle and (stable >= 2 or idle >= 4):
            return reply
        now = time.time()
        if now - last_change > gap and now - last_flash > gap:
            flash(t)
            last_flash, gap = now, min(gap * 2, 30)
        time.sleep(1.0)
    raise Fail(4, f"reply did not finish within {timeout}s. Partial reply:\n{reply or ''}")


def cmd_read(session, wait=0):
    """Re-read the latest reply; with a session, verify the chat and log it.
    With wait > 0, wait up to that many seconds for an unfinished reply."""
    if not session:
        return ax(app_target(), "reply")
    state, t = load_session(session)
    if not state["turns"]:
        raise Fail(3, "Nothing has been sent in this session yet.")
    view = ax(t, "state")
    if not matches_session(view, state):
        raise Fail(3, "The session's window does not show this session's chat; open that chat "
                      f"(title: {state.get('title')}) in it and retry.")
    if wait > 0:
        try:
            reply = wait_reply(t, state, wait)
        except Fail as e:
            if e.code != 4:
                raise
            raise Fail(4, f"The reply is not finished yet (waited {wait}s); run `read` again. "
                          f"{str(e).partition(chr(10))[2]}")
    else:
        reply = ax(t, "reply")
        if view["replies"] < len(state["turns"]) or view["generating"]:
            raise Fail(4, f"The reply is not finished yet. Partial reply:\n{reply or ''}")
    state["title"] = t.win_title
    if state.get("logged", 0) < len(state["turns"]):  # log each turn once
        prompt = state.pop("pending_prompt", None) or \
            state["turns"][-1] + "\n\n(recovered with `read`)"
        append_transcript(session, t.win_title, prompt, reply)
        state["logged"] = len(state["turns"])
    save_state(session, state)
    return reply


def opt(args, name):
    if name in args:
        i = args.index(name)
        val = args[i + 1]
        del args[i:i + 2]
        return val
    return None


def main():
    args = sys.argv[1:]
    if not args or args[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    os.makedirs(SESSIONS, exist_ok=True)
    lock = open(os.path.join(HOME_DIR, ".lock"), "w")
    try:
        if IS_WIN:
            msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        else:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:  # BlockingIOError on macOS, PermissionError on Windows
        print(json.dumps({"ok": False, "error": "Another agent is driving ChatGPT right now; "
                                                  "wait and retry."}, ensure_ascii=False))
        return 3
    try:
        cmd = args.pop(0)
        if IS_WIN and cmd in ("send", "read", "close") and args and not args[0].startswith("--"):
            args[0] = os.path.abspath(args[0]).replace(os.sep, "/")  # one spelling per session
        if cmd == "status":
            print(json.dumps(cmd_status(), ensure_ascii=False))
        elif cmd == "new":
            target = opt(args, "--target")
            print(json.dumps(cmd_new(args[0] if args else None, target), ensure_ascii=False))
        elif cmd == "send":
            effort = (opt(args, "--effort") or "high").lower()
            if effort not in (*EFFORT_LEVELS, "keep"):
                raise Fail(3, "--effort must be high, deep or keep")
            timeout = int(opt(args, "--timeout") or
                          (DEEP_TIMEOUT if effort == "deep" else DEFAULT_TIMEOUT))
            path = opt(args, "--file")
            wait = "--no-wait" not in args
            if not wait:
                args.remove("--no-wait")
            if not args:
                raise Fail(3, "usage: send SESSION [--file F] [--timeout S] [--no-wait] "
                              "[--effort high|deep|keep] < prompt")
            if path:
                with open(path, encoding="utf-8-sig") as f:  # PowerShell writes a BOM
                    prompt = f.read()
            else:
                prompt = sys.stdin.read()
            cmd_send(args[0], prompt, timeout, effort, wait)
        elif cmd == "read":
            wait = int(opt(args, "--wait") or 0)
            print(cmd_read(args[0] if args else None, wait) or "")
        elif cmd == "close":
            if not args:
                raise Fail(3, "usage: close SESSION")
            print(json.dumps(cmd_close(args[0])))
        else:
            print(__doc__)
            return 2
        return 0
    except Fail as e:
        code = 4 if POSTED else e.code
        msg = str(e)
        if POSTED:
            msg = (f"Prompt was sent, but its reply was not collected: {e} Do NOT re-send. "
                   f"When ChatGPT is reachable again, run `read <session>`.")
        print(json.dumps({"ok": False, "error": msg}, ensure_ascii=False))
        return code
    except Exception as e:  # never let a crash look like "nothing happened"
        code = 4 if POSTED else 3
        print(json.dumps({"ok": False, "error": f"internal error ({type(e).__name__}: {e}); "
                          + ("the prompt WAS posted - do NOT re-send, use `read <session>`."
                             if POSTED else "nothing was posted.")}, ensure_ascii=False))
        return code


if __name__ == "__main__":
    sys.exit(main())
