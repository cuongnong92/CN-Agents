"""Offline tests for the Windows reader (skills/ask-chatgpt/scripts/winui.py).

The fixture mirrors the UI Automation tree the ChatGPT Windows app (Electron)
exposed on 2026-11-28 for a short format-test chat. It is synthetic: no real
chat history, only the node shapes. Run: python tests/ask-chatgpt/test_winui.py
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "skills", "ask-chatgpt", "scripts"))
import winui  # noqa: E402

LABELS = {
    "gpt_said": ["ChatGPT đã nói:", "ChatGPT said:"],
    "you_said": ["Bạn đã nói:", "You said:"],
    "send": ["Gửi", "Send prompt", "Send"],
    "stop": ["Ngừng", "Dừng", "Stop", "Stop streaming", "Stop generating"],
    "voice": ["Bắt đầu Giọng nói", "Start voice", "Start Voice"],
    "new_chat": ["Trò chuyện mới", "New chat"],
    "copy": ["Sao chép", "Copy"],
    "ui_noise": ["Tùy chọn biểu đồ", "Chart options"],
    "model_picker": ["Chọn mô hình ChatGPT", "Choose ChatGPT model"],
    "effort_re": r"(\d) (?:trên|of|out of) 5\b",
    "composer": ["Hỏi ChatGPT", "Ask ChatGPT"],
}


def R(depth, typ, lct, name="", value="", cls="", toggle=""):
    return [depth, typ, lct, name, value, cls, toggle, True, False]


TURN_CLS = "sr-only m-0 select-none print:not-sr-only print:mt-6"


def chat_rows(generating=False, composer_value="Hỏi ChatGPT\n", work_on=False, title="Format test",
              finished=True):
    rows = [
        R(0, "Window", "window", "ChatGPT", cls="Chrome_WidgetWin_1"),
        R(1, "Document", "document", "", ""),  # an empty side document comes first
        R(1, "Document", "document", title, "app://-/index.html"),
        R(2, "Button", "button", "Chuyển chế độ, chế độ hiện tại: ChatGPT"),
        R(2, "Button", "button", "Trò chuyện mới"),
        R(2, "Group", "group", "Chế độ trình soạn thảo"),  # the Chat/Work switch
        R(3, "Button", "toggle button", "Trò chuyện", toggle="Off" if work_on else "On"),
        R(3, "Button", "toggle button", "Công việc", toggle="On" if work_on else "Off"),
        R(2, "Group", "group"),
        # user turn
        R(3, "Text", "heading", "Bạn đã nói:", cls=TURN_CLS),
        R(4, "Text", "text", "Bạn đã nói:"),
        R(3, "Group", "group"),
        R(4, "Group", "group", cls="Paragraph-x"),
        R(5, "Text", "text", "First paragraph with a "),
        R(5, "Hyperlink", "link", "https://example.org", "https://example.org/"),
        R(6, "Text", "text", "https://example.org"),
        R(4, "Group", "group", cls="Paragraph-x"),
        R(5, "Text", "text", "Second paragraph."),
        R(3, "Button", "button", "Sao chép tin nhắn"),
        # reply
        R(3, "Text", "heading", "ChatGPT đã nói:", cls=TURN_CLS),
        R(4, "Text", "text", "ChatGPT đã nói:"),
        R(3, "Group", "group"),
        R(4, "Text", "heading", "Format Test"),
        R(5, "Text", "strong", ""),
        R(6, "Text", "text", "Format Test"),
        R(4, "List", "list"),
        R(5, "ListItem", "list item", "Alpha"),
        R(6, "Text", "text", "• "),
        R(6, "Group", "group"),
        R(7, "Text", "text", "Alpha"),
        R(5, "ListItem", "list item", "Beta"),
        R(6, "Text", "text", "• "),
        R(6, "Group", "group"),
        R(7, "Text", "text", "Beta"),
        R(4, "Group", "group", cls="TableFrame"),
        R(5, "Table", "table"),
        R(6, "DataItem", "row"),
        R(7, "HeaderItem", "column header", "Name"),
        R(8, "Text", "text", "Name"),
        R(7, "HeaderItem", "column header", "Kind"),
        R(8, "Text", "text", "Kind"),
        R(6, "DataItem", "row"),
        R(7, "DataItem", "item", "a|b"),
        R(8, "Text", "text", "a|b"),
        R(7, "DataItem", "item", "x"),
        R(8, "Text", "text", "x"),
        # fenced code: header row with language + copy-code button, then CodeMirror
        R(4, "Group", "group"),
        R(5, "Group", "group"),
        R(6, "Group", "group"),
        R(7, "Text", "text", "Python"),
        R(6, "Button", "toggle button", "Bật tự động xuống dòng", toggle="Off"),
        R(6, "Button", "button", "Sao chép mã"),
        R(5, "Group", "group"),
        R(6, "Edit", "edit", "Chỉnh sửa code", "x = 1\nprint(x)", cls="cm-content"),
        R(7, "Group", "group", cls="cm-line"),
        R(8, "Text", "text", "x = 1"),
        R(7, "Group", "group", cls="cm-line"),
        R(8, "Text", "text", "print(x)"),
        R(4, "Group", "group"),
        R(5, "Text", "text", "Use "),
        R(5, "Text", "code", ""),
        R(6, "Text", "text", "print()"),
        R(5, "Text", "text", " for output."),
        R(4, "Group", "group"),
        R(5, "Hyperlink", "link", "python.org", "https://www.python.org/?utm_source=chatgpt.com"),
        R(6, "Text", "text", "python.org"),
        R(6, "Image", "graphic"),
    ] + ([
        R(3, "Button", "button", "Sao chép"),  # the reply toolbar: only once finished
        R(3, "Button", "button", "Chia sẻ"),
    ] if finished else []) + [
        # composer
        R(2, "Group", "group"),
        R(3, "Edit", "edit", "Hỏi ChatGPT", composer_value, cls="ProseMirror"),
        R(3, "Button", "button", "Chọn mô hình ChatGPT"),
        R(3, "Button", "button", "Ngừng" if generating else "Bắt đầu Giọng nói"),
    ]
    return rows


class WinUITest(unittest.TestCase):
    def test_state(self):
        st = winui.state(winui.build(chat_rows()), LABELS)
        self.assertEqual(st["replies"], 1)
        self.assertEqual(st["user_turns"], ["First paragraph with a https://example.org\nSecond paragraph."])
        self.assertEqual(st["composer"], "")  # placeholder only
        self.assertFalse(st["generating"])
        self.assertTrue(st["done_ui"])
        self.assertEqual(st["title"], "Format test")
        self.assertIn("new_chat", st["targets"])

    def test_state_generating_and_draft(self):
        st = winui.state(winui.build(chat_rows(generating=True, composer_value="draft\n")), LABELS)
        self.assertTrue(st["generating"])
        self.assertFalse(st["done_ui"])
        self.assertEqual(st["composer"], "draft")

    def test_reply_markdown(self):
        out = winui.reply(winui.build(chat_rows()), LABELS)
        self.assertEqual(out, "\n".join([
            "### Format Test",
            "• Alpha",
            "• Beta",
            "",
            "| Name | Kind |",
            "| --- | --- |",
            "| a\\|b | x |",
            "",
            "```Python",
            "x = 1",
            "print(x)",
            "```",
            "",
            "Use `print()` for output.",
            "[python.org](https://www.python.org/?utm_source=chatgpt.com)",
        ]))

    def test_no_reply(self):
        rows = [r for r in chat_rows() if r[3] != "ChatGPT đã nói:"]
        self.assertIsNone(winui.reply(winui.build(rows), LABELS))

    def test_ready_outline(self):
        text = winui.tree_text(winui.find_document(winui.build(chat_rows(work_on=True))))
        self.assertIn("chế độ hiện tại: ChatGPT", text)
        self.assertIn("toggle button Công việc, Value: 1", text)
        self.assertNotIn("toggle button Công việc, Value: 1",
                         winui.tree_text(winui.build(chat_rows(work_on=False))))

    def test_effort_ignores_reply_text(self):
        rows = chat_rows()
        i = next(k for k, r in enumerate(rows) if r[3] == "Use ")
        rows.insert(i, R(5, "Text", "text", "Confidence: 4 out of 5. "))
        st = winui.state(winui.build(rows), LABELS)
        self.assertIsNone(st["effort"])  # no picker open: no level, whatever the reply says
        self.assertFalse(st["menu_open"])

    def test_effort_and_menu(self):
        rows = chat_rows() + [
            R(1, "Menu", "menu", "Chọn mô hình ChatGPT"),
            R(2, "Text", "text", "Cao, 3 trên 5."),
            R(2, "MenuItem", "menu item", "Năng lượng"),
        ]
        rows[-3][0] = 3  # the menu sits inside the page document
        rows[-2][0] = 4
        rows[-1][0] = 4
        st = winui.state(winui.build(rows), LABELS)
        self.assertTrue(st["menu_open"])
        self.assertEqual(st["effort"], 3)


# A UI language with no known labels: every label list is empty, and browsers
# report translated LocalizedControlTypes ("tiêu đề", "biểu mẫu", "titre").
NO_LABELS = {k: ([] if isinstance(v, list) else v) for k, v in LABELS.items()}


def foreign(rows):
    """The same page in an unknown language: rename the turn headings."""
    names = {"Bạn đã nói:": "Vous avez dit :", "ChatGPT đã nói:": "ChatGPT a dit :"}
    out = []
    for r in rows:
        r = list(r)
        if r[3] in names:
            r[2], r[3] = "titre", names[r[3]]
        out.append(r)
    return out


class UnknownLanguageTest(unittest.TestCase):
    def test_turns_by_structure(self):
        st = winui.state(winui.build(foreign(chat_rows())), NO_LABELS)
        self.assertEqual(st["replies"], 1)
        self.assertEqual(len(st["user_turns"]), 1)
        self.assertTrue(st["user_turns"][0].startswith("First paragraph"))
        self.assertTrue(st["done_ui"])
        self.assertFalse(st["generating"])

    def test_streaming_reply_has_no_toolbar(self):
        st = winui.state(winui.build(foreign(chat_rows(finished=False))), NO_LABELS)
        self.assertTrue(st["generating"])
        self.assertFalse(st["done_ui"])

    def test_streaming_with_labels_too(self):
        st = winui.state(winui.build(chat_rows(finished=False)), LABELS)
        self.assertTrue(st["generating"])

    def test_reply_by_structure(self):
        with_labels = winui.reply(winui.build(chat_rows()), LABELS)
        self.assertEqual(winui.reply(winui.build(foreign(chat_rows())), NO_LABELS), with_labels)

    def test_button_before_reply_content(self):
        """A "thought for N s" button ahead of the reply must not cut it off."""
        def with_thinking(rows):
            i = next(k for k, r in enumerate(rows) if r[2] == "titre" and r[3] == "ChatGPT a dit :"
                     or r[3] == "ChatGPT đã nói:")
            return rows[:i + 2] + [R(3, "Button", "button", "Thought for 5s")] + rows[i + 2:]
        expected = winui.reply(winui.build(chat_rows()), LABELS)
        for rows, labels in ((chat_rows(), LABELS), (foreign(chat_rows()), NO_LABELS)):
            root = winui.build(with_thinking(rows))
            self.assertEqual(winui.reply(root, labels), expected)
            self.assertTrue(winui.state(root, labels)["done_ui"])
        streaming = winui.build(with_thinking(foreign(chat_rows(finished=False))))
        self.assertTrue(winui.state(streaming, NO_LABELS)["generating"])

    def test_work_tab_by_toggle_state(self):
        self.assertTrue(winui.state(winui.build(chat_rows(work_on=True)), NO_LABELS)["work_tab"])
        self.assertFalse(winui.state(winui.build(chat_rows()), NO_LABELS)["work_tab"])

    def test_outline_uses_control_types(self):
        text = winui.tree_text(winui.build(foreign(chat_rows(work_on=True))))
        self.assertIn("toggle button Công việc, Value: 1", text)
        self.assertIn("button Trò chuyện mới", text)


if __name__ == "__main__":
    unittest.main()
