"""Windows backend for chatgpt.py: reads and drives a ChatGPT window through
UI Automation (uiachat.ps1). The counterpart of axchat.swift on macOS.

uiachat.ps1 only dumps the raw UIA tree and performs single actions; the chat
logic (turns, reply detection, markdown rendering) lives here so it can be
tested against saved dumps without a live window.
"""
import json
import os
import re
import subprocess
import tempfile
import time

PS1 = os.path.join(os.path.dirname(os.path.abspath(__file__)), "uiachat.ps1")

# LocalizedControlType values. Chromium reports these in the OS display language;
# the English ones are verified, extend the lists for other Windows languages.
HEADING = {"heading", "tiêu đề"}
INLINE_CODE = {"code", "mã"}
POPUP = {"pop up button", "pop-up button"}

VK = {"Left": 0x25, "Right": 0x27, "Escape": 0x1B}


class UIAError(Exception):
    pass


def run(op, timeout=90, **kw):
    """Run one uiachat.ps1 op and return its JSON result."""
    fd_in, path_in = tempfile.mkstemp(suffix=".json", prefix="uiachat-")
    fd_out, path_out = tempfile.mkstemp(suffix=".json", prefix="uiachat-")
    os.close(fd_out)
    try:
        with os.fdopen(fd_in, "w", encoding="utf-8") as f:
            json.dump({"op": op, **kw}, f, ensure_ascii=False)
        try:
            p = subprocess.run(
                ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
                 "-File", PS1, path_in, path_out],
                capture_output=True, text=True, encoding="utf-8", errors="replace",
                timeout=timeout, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        except subprocess.TimeoutExpired:
            raise UIAError(f"UI Automation '{op}' timed out (window busy or screen locked)")
        try:
            with open(path_out, encoding="utf-8-sig") as f:
                out = json.load(f)
        except (OSError, ValueError):
            raise UIAError(f"uiachat.ps1 '{op}' gave no result: {p.stderr.strip()[-400:]}")
        return out
    finally:
        for path in (path_in, path_out):
            try:
                os.remove(path)
            except OSError:
                pass


# ---------------------------------------------------------------- tree
class Node:
    __slots__ = ("type", "lct", "name", "value", "cls", "toggle", "enabled", "focused", "kids", "parent")

    def __init__(self, row, parent):
        (_, self.type, self.lct, self.name, self.value, self.cls,
         self.toggle, self.enabled, self.focused) = row
        self.lct = (self.lct or "").lower()
        self.name = self.name or ""
        self.value = self.value or ""
        self.cls = self.cls or ""
        self.kids, self.parent = [], parent

    def walk(self):
        stack = [self]
        while stack:
            n = stack.pop()
            yield n
            stack.extend(reversed(n.kids))


def build(rows):
    root, stack = None, []
    for row in rows:
        depth = row[0]
        while len(stack) > depth:
            stack.pop()
        parent = stack[-1] if stack else None
        node = Node(row, parent)
        if parent is None:
            root = node
        else:
            parent.kids.append(node)
        stack.append(node)
    return root


def dump(hwnd, tries=6):
    """The window's UIA tree. Chromium builds its accessibility tree lazily on the
    first query, so retry until the web document shows up."""
    for i in range(tries):
        r = run("dump", hwnd=hwnd)
        if not r.get("ok"):
            raise UIAError(f"cannot read the window: {r.get('error')}")
        root = build(r["nodes"])
        if root and find_document(root).kids:
            return root
        time.sleep(1.0)
    raise UIAError("the window shows no web content (still loading, or accessibility is off)")


# ---------------------------------------------------------------- text helpers
def is_button(n):
    return n.type in ("Button", "CheckBox", "SplitButton", "MenuItem")


def plain_text(n):
    if n.type == "Text" and not n.kids:
        return n.name
    if is_button(n) or n.type == "Image":
        return ""
    return "".join(plain_text(k) for k in n.kids)


def message_text(n):
    """A user message's text, one line per paragraph."""
    if n.type == "Text" and not n.kids:
        return n.name
    if is_button(n) or n.type == "Image":
        return ""
    parts = [message_text(k) for k in n.kids]
    sep = "\n" if any(k.type in ("Group", "List", "ListItem") for k in n.kids) else ""
    return sep.join(p for p in parts if p) if sep else "".join(parts)


def find_document(root):
    """The ChatGPT page. A browser window also holds empty documents (side panels,
    other frames), so prefer the one showing chatgpt.com or the app's page."""
    docs = [n for n in root.walk() if n.type == "Document"]
    for d in docs:
        if d.value.startswith(("https://chatgpt.com", "https://chat.openai.com", "app://")):
            return d
    return max(docs, key=lambda d: len(d.kids), default=root)


# ---------------------------------------------------------------- turns
# The turn headings ("You said:" / "ChatGPT said:") are screen-reader-only
# headings that become visible when printing. That utility class is the same in
# every UI language, so it finds the turns even when the labels are unknown.
TURN_CLASS = "print:not-sr-only"
# "Cao, 3 trên 5." / "High, 3 of 5" / "3 out of 5": one or two words between the
# numbers, with spaces, so a model name such as "5.5" never matches.
EFFORT_DIGITS = re.compile(r"(?<![\d.])([1-5]) (?:[^\s\d]+ ){1,2}5(?![.,]?\d)")


def turn_heads(doc, labels):
    """[(heading, "you"|"gpt")] in page order. A heading whose name is a known
    label takes that role; an unknown-language heading takes the opposite role of
    the turn before it (turns alternate, and a chat starts with the user)."""
    gpt, you = set(labels["gpt_said"]), set(labels["you_said"])
    out = []
    for n in doc.walk():
        # The class marks a turn heading in any language; LocalizedControlType
        # is itself translated (Chrome in Vietnamese says "tiêu đề"), so it only
        # backs up the label match.
        is_turn = TURN_CLASS in n.cls.split()
        if not is_turn and n.lct not in HEADING:
            continue
        name = n.name.strip()
        if name in gpt:
            role = "gpt"
        elif name in you:
            role = "you"
        elif is_turn:
            role = "gpt" if out and out[-1][1] == "you" else "you"
        else:
            continue
        out.append((n, role))
    return out


def turn_body(head, heads, labels=None):
    """The siblings after a turn heading, up to the next turn heading, split into
    (content, toolbar). The toolbar is the trailing run of buttons; it appears
    only once a reply has finished. Buttons before or between content groups (a
    "thought for N s" or sources button) stay in the content, where rendering
    skips them. With known labels, the copy button marks the toolbar's start."""
    if head.parent is None:
        return [], []
    stops = {id(h) for h, _ in heads}
    sibs = head.parent.kids
    body = []
    for k in sibs[sibs.index(head) + 1:]:
        if id(k) in stops:
            break
        body.append(k)
    copy = set(labels["copy"]) if labels else set()
    for i, k in enumerate(body):
        if k.type == "Button" and k.name in copy:
            return body[:i], body[i:]
    end = len(body)
    while end and body[end - 1].type == "Button":
        end -= 1
    return body[:end], body[end:]


def work_tab_on(doc):
    """True when the composer's Chat/Work switch shows Work: a group of exactly
    two toggle buttons whose second one is on."""
    for n in doc.walk():
        toggles = [k for k in n.kids if k.toggle in ("On", "Off")]
        if n.type == "Group" and len(n.kids) == 2 and len(toggles) == 2:
            return toggles[1].toggle == "On"
    return False


# ---------------------------------------------------------------- state
def state(root, labels):
    """Same shape as axchat's state, plus title and effort for Windows.
    Known labels are used first; structure covers UI languages without labels."""
    st = {"user_turns": [], "replies": 0, "generating": False, "done_ui": False,
          "composer": None, "targets": {}, "title": "", "effort": None, "menu_open": False,
          "work_tab": False}
    doc = find_document(root)
    st["title"] = doc.name
    heads = turn_heads(doc, labels)
    last_gpt = None
    for h, role in heads:
        if role == "gpt":
            st["replies"] += 1
            last_gpt = h
        else:
            content, _ = turn_body(h, heads, labels)
            msg = next((t for t in (message_text(k).strip() for k in content[:4]) if t), "")
            st["user_turns"].append(msg)
    finished = None
    if last_gpt is not None and st["replies"] >= len(st["user_turns"]):
        content, toolbar = turn_body(last_gpt, heads, labels)
        finished = bool(toolbar)
    for n in doc.walk():
        if n.type == "Button":
            if n.name in labels["stop"]:
                st["generating"] = True
            if n.name in labels["voice"] or n.name in labels["send"]:
                st["done_ui"] = True
            for key in ("send", "new_chat"):
                if n.name in labels[key]:
                    st["targets"].setdefault(key, True)
        elif n.type == "Edit" and "cm-content" not in n.cls and st["composer"] is None:
            if "ProseMirror" in n.cls or n.name in labels["composer"]:
                v = n.value.strip()
                st["composer"] = "" if v == n.name.strip() else v
                st["targets"]["composer"] = True
        elif n.type == "Menu":
            # The model picker is the only pop-up menu; its slider text "N trên 5"
            # is read only in there, so a reply saying "4 out of 5" never counts.
            st["menu_open"] = True
            for d in n.walk():
                m = EFFORT_DIGITS.search(d.name) if d.type == "Text" else None
                if m and st["effort"] is None:
                    st["effort"] = int(m.group(1))
    # Structure: a reply without its toolbar is still being written.
    if finished is False:
        st["generating"] = True
        st["done_ui"] = False
    elif finished:
        st["done_ui"] = st["done_ui"] or not st["generating"]
    elif not heads and st["composer"] is not None:
        st["done_ui"] = True  # an empty chat is ready
    st["work_tab"] = work_tab_on(doc)
    return st


def tree_text(root):
    """An orca-style outline ("<role> <name>") used for the ready checks. Roles
    come from the control type, not LocalizedControlType, which browsers translate."""
    lines = []
    for n in root.walk():
        role = n.type.lower()
        if n.type == "Button" and n.toggle in ("On", "Off"):
            role = "toggle button"
        line = f"{role} {n.name}".rstrip()
        if n.toggle == "On":
            line += ", Value: 1"
        lines.append(line)
    return "\n".join(lines)


# ---------------------------------------------------------------- reply rendering
class Renderer:
    def __init__(self, labels):
        self.copy = labels["copy"]
        self.ignore = set(labels.get("ui_noise") or labels.get("ignore") or [])
        self.out = ""

    def newline(self):
        o = self.out
        if not o or o.endswith("\n") or o.endswith("• ") or re.search(r"\d+\. $", o):
            return
        self.out += "\n"

    def is_copy_code(self, n):
        return n.type == "Button" and any(n.name.startswith(c) and n.name != c for c in self.copy)

    def is_code_header(self, n):
        return n.type == "Group" and any(self.is_copy_code(k) for k in n.kids)

    @staticmethod
    def code_header(n):
        """A fenced code block: a header row (language + buttons) next to a
        CodeMirror editor. Found by structure, so any UI language works."""
        if not any(d.type == "Edit" and "cm-content" in d.cls for d in n.walk()):
            return None
        for k in n.kids:
            if k.type == "Group" and any(is_button(b) for b in k.kids) and \
                    not any(d.type == "Edit" for d in k.walk()):
                return k
        return None

    @staticmethod
    def code_body(n):
        for d in n.walk():
            if d.type == "Edit" and "cm-content" in d.cls and d.value:
                return d.value
        lines = [plain_text(d) for d in n.walk() if "cm-line" in d.cls.split()]
        return "\n".join(lines) if lines else plain_text(n)

    def fence(self, lang, body):
        self.newline()
        self.out += f"\n```{lang}\n{body.strip(chr(10))}\n```\n\n"

    def table(self, n):
        # a row is a node whose children are all cells; works in any UI language
        cells = ("HeaderItem", "DataItem")
        rows = [d for d in n.walk() if d is not n and d.kids and
                all(k.type in cells for k in d.kids)]
        self.newline()
        self.out += "\n"
        for i, row in enumerate(rows):
            cells = [plain_text(c).replace("\n", " ").replace("|", "\\|") for c in row.kids]
            self.out += "| " + " | ".join(cells) + " |\n"
            if i == 0:
                self.out += "|" + " --- |" * len(cells) + "\n"
        self.out += "\n"

    def seq(self, kids):
        for k in kids:
            self.render(k)

    def render(self, n):
        header = next((k for k in n.kids if self.is_code_header(k)), None) or self.code_header(n)
        if header is not None:
            self.fence(plain_text(header).strip(), self.code_body(n))
            return
        if n.lct in INLINE_CODE:
            self.out += "`" + plain_text(n) + "`"
            return
        if n.lct in HEADING:
            self.newline()
            self.out += "\n### " + (plain_text(n) or n.name).strip() + "\n"
            return
        t = n.type
        if t == "Text" and not n.kids:
            self.out += n.name
        elif t == "Table":
            self.table(n)
        elif t == "Hyperlink":
            text = plain_text(n) or n.name
            self.out += f"[{text}]({n.value})" if n.value else text
        elif n.lct in POPUP:
            if n.name and n.name not in self.ignore:
                self.out += f" [source: {n.name}]"
        elif t == "Slider":
            self.out += "[interactive slider omitted]"
        elif is_button(n) or t in ("Image", "Edit"):
            pass
        elif any(k.type == "Slider" for k in n.kids):
            self.newline()
            self.out += "[interactive widget omitted]\n"
        else:
            block = t in ("Group", "List", "ListItem", "Document")
            if block:
                self.newline()
            self.seq(n.kids)
            if block:
                self.newline()


def reply(root, labels):
    """The latest reply as markdown, or None."""
    heads = turn_heads(find_document(root), labels)
    gpt_heads = [h for h, role in heads if role == "gpt"]
    if not gpt_heads:
        return None
    body, _ = turn_body(gpt_heads[-1], heads, labels)  # stops at the reply toolbar
    r = Renderer(labels)
    r.seq(body)
    out = re.sub(r"(?m)^(•|\d+\.) \1 ", r"\1 ", r.out)
    out = re.sub(r"\n{3,}", "\n\n", out).strip()
    return out or None
