// Read a ChatGPT window straight from the macOS accessibility API. orca's
// tree view abbreviates long items and stops at 1200 nodes; this does neither.
// Input: one JSON object on stdin:
//   {"mode": "reply"|"state"|"set_composer", "window": ID, "pid": N,
//    "frame": [x,y,w,h], "title": "...", "text": "..." (set_composer only),
//    "labels": {"gpt_said": [...], "you_said": [...], "copy": [...],
//               "stop": [...], "voice": [...], "send": [...], "ignore": [...]}}
// The window is matched by CGWindowID; exit 3 unless exactly one window matches.
// mode "reply": print the latest reply as markdown; exit 1 if none.
// mode "state": print JSON {user_turns, replies, generating, done_ui, composer,
//               targets: {composer, send, new_chat: [x,y] window-local centre}}.
// mode "set_composer": also needs "text"; writes it into the message box.
// Compiled on demand by chatgpt.py.
import ApplicationServices
import Foundation

struct Labels: Decodable {
    let gpt_said, you_said, copy, stop, voice, send, new_chat, ignore: [String]
}
struct Config: Decodable {
    let mode: String
    let text: String?
    let window: UInt32   // CGWindowID, as orca reports it
    let pid: Int32
    let frame: [Double]
    let title: String
    let labels: Labels
}
guard let cfg = try? JSONDecoder().decode(Config.self, from: FileHandle.standardInput.readDataToEndOfFile()),
      cfg.frame.count == 4 else {
    FileHandle.standardError.write("axchat: bad JSON config on stdin\n".data(using: .utf8)!)
    exit(2)
}
let gptSaid = Set(cfg.labels.gpt_said)
let youSaid = Set(cfg.labels.you_said)
let stopLabels = Set(cfg.labels.copy)        // reply toolbar starts at its copy button
let ignoreLabels = Set(cfg.labels.ignore)
let frameArg = cfg.frame
let windowTitle = cfg.title
let pid = cfg.pid

func attr(_ e: AXUIElement, _ a: String) -> AnyObject? {
    var v: AnyObject?
    return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil
}
func str(_ e: AXUIElement, _ a: String) -> String { attr(e, a) as? String ?? "" }
func children(_ e: AXUIElement) -> [AXUIElement] { attr(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] }
func role(_ e: AXUIElement) -> String { str(e, kAXRoleAttribute) }
func classes(_ e: AXUIElement) -> String { (attr(e, "AXDOMClassList") as? [String] ?? []).joined(separator: " ") }
func label(_ e: AXUIElement) -> String {
    for a in [kAXTitleAttribute, kAXDescriptionAttribute, kAXValueAttribute] {
        let s = str(e, a)
        if !s.isEmpty { return s }
    }
    // headings often carry their text only in a child static text
    return children(e).map { str($0, kAXValueAttribute) }.joined()
}

// Walk the window once: headings of both kinds, buttons, the composer.
var found: (parent: AXUIElement, index: Int)?
var userTurns: [String] = []
var replies = 0
var generating = false, doneUI = false
var composer: String? = nil
var composerEl: AXUIElement? = nil
var targets: [String: [Double]] = [:]
var visited = 0
// Window-local centre of an element with a real on-screen frame.
func centre(_ e: AXUIElement) -> [Double]? {
    guard let p = attr(e, kAXPositionAttribute), let z = attr(e, kAXSizeAttribute) else { return nil }
    var pt = CGPoint.zero, sz = CGSize.zero
    AXValueGetValue(p as! AXValue, .cgPoint, &pt)
    AXValueGetValue(z as! AXValue, .cgSize, &sz)
    if sz.width < 2 || sz.height < 2 { return nil }
    return [Double(pt.x + sz.width / 2) - frameArg[0], Double(pt.y + sz.height / 2) - frameArg[1]]
}
let buttonRoles: Set<String> = ["AXButton", "AXCheckBox", "AXPopUpButton"]
func textOf(_ e: AXUIElement) -> String {
    if role(e) == "AXStaticText" { return str(e, kAXValueAttribute) }
    if buttonRoles.contains(role(e)) { return "" }
    return children(e).map(textOf).joined()
}
func search(_ e: AXUIElement) {
    visited += 1
    if visited > 50000 { return }
    let kids = children(e)
    for (i, k) in kids.enumerated() {
        let r = role(k)
        if r == "AXHeading" {
            let l = label(k).trimmingCharacters(in: .whitespaces)
            if gptSaid.contains(l) { found = (e, i); replies += 1 }
            if youSaid.contains(l) {
                // the user's message is the first sibling with text after the heading
                let msg = kids.dropFirst(i + 1).prefix(4).map(textOf)
                    .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? ""
                userTurns.append(msg)
            }
        } else if r == "AXButton" {
            let l = label(k)
            if cfg.labels.stop.contains(l) { generating = true }
            if cfg.labels.voice.contains(l) || cfg.labels.send.contains(l) { doneUI = true }
            if cfg.labels.send.contains(l), let c = centre(k) { targets["send"] = c }
            if cfg.labels.new_chat.contains(l), targets["new_chat"] == nil, let c = centre(k) {
                targets["new_chat"] = c
            }
        } else if r == "AXTextArea" && !classes(k).contains("cm-content") {  // not a code editor
            let v = str(k, kAXValueAttribute).trimmingCharacters(in: .whitespacesAndNewlines)
            let placeholder = str(k, kAXDescriptionAttribute).trimmingCharacters(in: .whitespaces)
            composer = (v == placeholder) ? "" : v
            composerEl = k
            if let c = centre(k) { targets["composer"] = c }
        }
        search(k)
    }
}
let app = AXUIElementCreateApplication(pid)
func frame(_ w: AXUIElement) -> CGRect? {
    guard let p = attr(w, kAXPositionAttribute), let z = attr(w, kAXSizeAttribute) else { return nil }
    var pt = CGPoint.zero, sz = CGSize.zero
    AXValueGetValue(p as! AXValue, .cgPoint, &pt)
    AXValueGetValue(z as! AXValue, .cgSize, &sz)
    return CGRect(origin: pt, size: sz)
}
@_silgen_name("_AXUIElementGetWindow")
func _AXUIElementGetWindow(_ element: AXUIElement, _ id: UnsafeMutablePointer<CGWindowID>) -> AXError

var matches: [AXUIElement] = []
for w in (attr(app, kAXWindowsAttribute) as? [AXUIElement] ?? []) {
    var wid = CGWindowID(0)
    if _AXUIElementGetWindow(w, &wid) == .success {
        if wid == cfg.window { matches.append(w) }
    } else if let f = frame(w),  // fallback when the private call is unavailable
              abs(f.minX - frameArg[0]) <= 2 && abs(f.minY - frameArg[1]) <= 2 &&
              abs(f.width - frameArg[2]) <= 2 && abs(f.height - frameArg[3]) <= 2 &&
              str(w, kAXTitleAttribute) == windowTitle {
        matches.append(w)
    }
}
guard matches.count == 1 else {
    FileHandle.standardError.write("axchat: \(matches.count) windows match; need exactly 1\n".data(using: .utf8)!)
    exit(3)
}
search(matches[0])

if cfg.mode == "set_composer" {
    guard let el = composerEl, let text = cfg.text else { exit(1) }
    // WebKit ignores a value written to a contenteditable that does not hold
    // focus (it reports success all the same), and closing the model picker
    // leaves focus on the picker button, so focus the message box first.
    // This moves focus inside the page only; the app is not brought forward.
    AXUIElementSetAttributeValue(el, kAXFocusedAttribute as CFString, kCFBooleanTrue)
    let err = AXUIElementSetAttributeValue(el, kAXValueAttribute as CFString, text as CFTypeRef)
    exit(err == .success ? 0 : 1)
}
if cfg.mode == "state" {
    let obj: [String: Any] = ["user_turns": userTurns, "replies": replies, "generating": generating,
                              "done_ui": doneUI, "composer": composer as Any? ?? NSNull(),
                              "targets": targets]
    let data = try! JSONSerialization.data(withJSONObject: obj)
    print(String(data: data, encoding: .utf8)!)
    exit(0)
}
guard let (parent, start) = found else { exit(1) }

var out = ""
func newline() {
    // keep a list item's text on its marker's line
    if out.isEmpty || out.hasSuffix("\n") || out.hasSuffix("• ") ||
        out.range(of: "\\d+\\. $", options: .regularExpression) != nil { return }
    out += "\n"
}
// A code block's header row holds the language label and a "copy code" button,
// whose label starts with one of the reply-toolbar copy labels ("Sao chép mã").
func isCodeHeader(_ e: AXUIElement) -> Bool {
    role(e) == "AXGroup" && children(e).contains { k in
        role(k) == "AXButton" && stopLabels.contains { label(k).hasPrefix($0) && label(k) != $0 }
    }
}
// Code text: <pre> groups carry their own newlines; CodeMirror lines do not.
func codeText(_ e: AXUIElement) -> String {
    if role(e) == "AXStaticText" { return str(e, kAXValueAttribute) }
    if ["AXButton", "AXCheckBox", "AXPopUpButton"].contains(role(e)) { return "" }
    let inner = children(e).map(codeText).joined()
    return classes(e).split(separator: " ").contains("cm-line") ? inner + "\n" : inner
}
func plainText(_ e: AXUIElement) -> String {
    if role(e) == "AXStaticText" { return str(e, kAXValueAttribute) }
    if ["AXButton", "AXCheckBox", "AXPopUpButton"].contains(role(e)) { return "" }
    return children(e).map(plainText).joined()
}
let blockRoles: Set<String> = ["AXGroup", "AXList", "AXParagraph", "AXBlockQuote"]

func renderTable(_ e: AXUIElement) {
    let rows = children(e).filter { role($0) == "AXRow" }  // skip AXColumn duplicates
    newline(); out += "\n"
    for (i, row) in rows.enumerated() {
        let cells = children(row).map {
            plainText($0).replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "|", with: "\\|")
        }
        out += "| " + cells.joined(separator: " | ") + " |\n"
        if i == 0 { out += "|" + String(repeating: " --- |", count: cells.count) + "\n" }
    }
    out += "\n"
}

func isCopyCode(_ e: AXUIElement) -> Bool {
    role(e) == "AXButton" && stopLabels.contains { label(e).hasPrefix($0) && label(e) != $0 }
}
func isCodePart(_ e: AXUIElement) -> Bool {
    let c = classes(e)
    return c.contains("cm-") || str(e, kAXSubroleAttribute) == "AXCodeStyleGroup" ||
        ["AXButton", "AXCheckBox"].contains(role(e))
}
// Render siblings in order. Safari flattens a code block's header into the
// sibling list: [lang group, toggles, "copy code" button, ..., code groups].
func renderSeq(_ kids: [AXUIElement]) {
    var skip = Set<Int>()
    var fences: [Int: (String, [Int])] = [:]  // lang index -> (lang, code indexes)
    for (j, k) in kids.enumerated() where isCopyCode(k) {
        guard let li = (max(0, j - 3)..<j).reversed().first(where: {
            role(kids[$0]) == "AXGroup" && !plainText(kids[$0]).isEmpty }) else { continue }
        var code: [Int] = []
        var n = j + 1
        while n < kids.count && isCodePart(kids[n]) { code.append(n); n += 1 }
        fences[li] = (plainText(kids[li]).trimmingCharacters(in: .whitespacesAndNewlines), code)
        skip.formUnion(li + 1..<n)
    }
    for (i, k) in kids.enumerated() where !skip.contains(i) {
        if let (lang, code) = fences[i] {
            let body = code.map { codeText(kids[$0]) }.joined()
            newline(); out += "\n```\(lang)\n" + body.trimmingCharacters(in: .newlines) + "\n```\n\n"
        } else {
            render(k)
        }
    }
}

func render(_ e: AXUIElement) {
    let r = role(e)
    let kids = children(e)
    // fenced code block: a header (language + "copy code" button) then the code
    if let header = kids.first(where: isCodeHeader) {
        let lang = plainText(header).trimmingCharacters(in: .whitespacesAndNewlines)
        let body = kids.filter { !CFEqual($0, header) }.map(codeText).joined()
        newline(); out += "\n```\(lang)\n" + body.trimmingCharacters(in: .newlines) + "\n```\n\n"
        return
    }
    if str(e, kAXSubroleAttribute) == "AXCodeStyleGroup" {  // inline code
        out += "`" + plainText(e) + "`"
        return
    }
    switch r {
    case "AXStaticText":
        out += str(e, kAXValueAttribute)
    case "AXTable":
        renderTable(e)
    case "AXHeading":
        newline(); out += "\n### " + label(e) + "\n"
    case "AXLink":
        let text = kids.map { str($0, kAXValueAttribute) }.joined()
        let url = (attr(e, kAXURLAttribute) as? URL)?.absoluteString ?? ""
        out += url.isEmpty ? text : "[\(text)](\(url))"
    case "AXListMarker":
        newline(); out += str(e, kAXValueAttribute).trimmingCharacters(in: .whitespaces) + " "
    case "AXPopUpButton":
        let l = label(e)
        if !l.isEmpty && !ignoreLabels.contains(l) { out += " [source: \(l)]" }
    case "AXSlider":
        out += "[interactive slider omitted]"
    case "AXButton", "AXImage", "AXCheckBox", "AXIncrementor":
        break
    default:
        // a widget built around a slider: keep one placeholder, drop its tick labels
        if kids.contains(where: { role($0) == "AXSlider" }) {
            newline(); out += "[interactive widget omitted]\n"
            return
        }
        let block = blockRoles.contains(r)
        if block { newline() }
        renderSeq(kids)
        if block { newline() }
    }
}

var replyKids: [AXUIElement] = []
for k in children(parent).dropFirst(start + 1) {
    if role(k) == "AXHeading" && (gptSaid.contains(label(k)) || youSaid.contains(label(k))) { break }
    if role(k) == "AXButton" && stopLabels.contains(label(k)) { break }  // reply toolbar
    replyKids.append(k)
}
renderSeq(replyKids)
// collapse runs of blank lines
let cleaned = out
    .replacingOccurrences(of: "(?m)^(•|\\d+\\.) \\1 ", with: "$1 ", options: .regularExpression)
    .replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
print(cleaned.trimmingCharacters(in: .whitespacesAndNewlines))
