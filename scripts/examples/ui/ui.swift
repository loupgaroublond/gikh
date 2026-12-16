// The UI helper of the W09 GUI checks (docs/w09-test-plan.md §2.1, Q17). Compiled with swiftc into
// name: the UI helper of the W09 GUI checks (Accessibility and CGEvent steps, window screenshots)
// the check's temporary directory; never committed as a binary. GUI only: it acts on a running app
// of the logged-in, unlocked session through the Accessibility API and CGEvent, and needs the
// Accessibility permission (and Screen Recording for `shot`) for the process that runs the check.
//
//   ui trusted                              exit 0 if this process may use the Accessibility API
//   ui window <pid>                         the id of the app's checked window (see "Safety")
//   ui shot <pid> <png>                     screencapture of exactly that window (-o: no shadow)
//   ui has-window <pid> <text>              exit 0 if a standard window's title contains <text>
//   ui click-row <pid> <text>               press the first row, cell, outline row or text whose
//                                           title, value or description contains <text>
//   ui right-click-row <pid> <text>         the same element, with a secondary click (context menu)
//   ui click-button <pid> <title>           press the first button (or checkbox, radio button,
//                                           menu item, tab) whose title or description is <title>
//   ui key <pid> <combo>                    a key chord: cmd+n, cmd+shift+o, return, escape, tab,
//                                           up, down, left, right, space, delete
//   ui type <pid> <text>                    type Unicode text into the focused element
//   ui drag <pid> <x1>,<y1> <x2>,<y2>       a mouse drag between points relative to the window's
//                                           top left corner, in 20 steps
//   ui long-press <pid> <x>,<y> <seconds>   hold the mouse button down at a window point
//   ui click-at <pid> <x>,<y>               a click at a window point
//   ui hover <pid> <x>,<y>                  move the pointer to a window point, no button (a chart's
//                                           selection on macOS follows the pointer)
//
//   ui dump <pid>                           roles, subroles and identifiers of the app's AX tree (no
//                                           titles, no values) and the file-panel signal of any sheet
//   ui --sheet <command> …                  the same command on a row flagged `sheet` (D-0095)
//
// Safety (when in doubt it does nothing, prints a line starting "NOT RUN:" and exits 2):
// - The checked window: the app must have at least one Accessibility window; every one of them must be
//   a standard window (subrole AXStandardWindow), so no dialog and no panel window; no window may
//   carry a sheet, except with --sheet exactly one, touching its window, that is positively the
//   app's own: every element of its accessibility subtree belongs to the app's process and has one
//   of the roles the app's own sheets use (a browser, outline, table, list, split view, a remote
//   view or anything unreadable refuses: when the helper cannot tell, it refuses);
//   every on-screen layer-0 window of the pid of 50×50 or more must have the frame of one of those
//   standard windows (or of that sheet). `shot` captures exactly the largest such window by its
//   CGWindowID (with a sheet, macOS captures the window with its attached sheet, the window group;
//   the image is checked to cover both frames). It checks the same again after capturing (else the
//   PNG is deleted).
// - Before every event: the app is the frontmost application (activation is waited for up to 2 s)
//   and the frontmost layer-0 window on screen is the app's. Before every mouse event, the point
//   lies inside the checked window, and the element under it (Accessibility hit test) is the app's.
//   Keyboard events are posted to the app's pid. A drag whose later step fails a check stops there.
// Exit status 0 on success; 1 when the step itself fails (one line says why); 2 for NOT RUN.
import AppKit
import ApplicationServices
import CoreGraphics
import Foundation
import ImageIO

func die(_ why: String) -> Never {
    print(why)
    exit(1)
}

func refuse(_ why: String) -> Never {
    print("NOT RUN: " + why + "; no event was sent and no screenshot taken by this step")
    exit(2)
}

var args = CommandLine.arguments
// `ui --sheet <command> …`: the row of screens.tsv is marked `sheet` (decision D-0095): exactly one
// sheet of the app's own (an editor, a confirmation dialog) is allowed, never a file panel.
let allowSheet = args.count >= 2 && args[1] == "--sheet"
if allowSheet { args.remove(at: 1) }
guard args.count >= 2 else { die("usage: ui [--sheet] <command> <pid> …") }
let command = args[1]

if command == "trusted" {
    exit(AXIsProcessTrusted() ? 0 : 1)
}
guard args.count >= 3, let pid = Int32(args[2]) else { die("usage: ui \(command) <pid> …") }
guard AXIsProcessTrusted() else {
    refuse("the Accessibility permission is missing for the process running this check (System Settings > Privacy & Security > Accessibility)")
}

func attribute(_ e: AXUIElement, _ name: String) -> AnyObject? {
    var value: AnyObject?
    return AXUIElementCopyAttributeValue(e, name as CFString, &value) == .success ? value : nil
}

func children(_ e: AXUIElement) -> [AXUIElement] {
    (attribute(e, kAXChildrenAttribute) as? [AXUIElement]) ?? []
}

/// Title, value, description and help, NFC-normalized (Yiddish text may be composed differently in
/// screens.tsv and in the app's strings).
func texts(_ e: AXUIElement) -> [String] {
    [kAXTitleAttribute, kAXValueAttribute, kAXDescriptionAttribute, kAXHelpAttribute]
        .compactMap { attribute(e, $0) as? String }
        .map { $0.precomposedStringWithCanonicalMapping }
}
func nfc(_ s: String) -> String { s.precomposedStringWithCanonicalMapping }

func frame(_ e: AXUIElement) -> CGRect? {
    guard let p = attribute(e, kAXPositionAttribute), let s = attribute(e, kAXSizeAttribute),
          CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
    var origin = CGPoint.zero, size = CGSize.zero
    guard AXValueGetValue(p as! AXValue, .cgPoint, &origin), AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
    return CGRect(origin: origin, size: size)
}

func near(_ a: CGRect, _ b: CGRect) -> Bool {
    abs(a.minX - b.minX) <= 2 && abs(a.minY - b.minY) <= 2 && abs(a.width - b.width) <= 2 && abs(a.height - b.height) <= 2
}

struct CGWin { let id: Int; let pid: Int32; let layer: Int; let bounds: CGRect; let alpha: Double }

/// Every on-screen window, front to back (the order CGWindowListCopyWindowInfo gives).
func onScreenWindows() -> [CGWin] {
    let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { return [] }
    return list.compactMap { w in
        guard let owner = w[kCGWindowOwnerPID as String] as? Int32,
              let layer = w[kCGWindowLayer as String] as? Int,
              let b = w[kCGWindowBounds as String] as? [String: Double],
              let x = b["X"], let y = b["Y"], let width = b["Width"], let height = b["Height"],
              let id = w[kCGWindowNumber as String] as? Int else { return nil }
        return CGWin(id: id, pid: owner, layer: layer, bounds: CGRect(x: x, y: y, width: width, height: height),
                     alpha: w[kCGWindowAlpha as String] as? Double ?? 1)
    }
}

struct Checked { let window: CGWin; let sheet: CGWin? }

/// The roles of the app's own sheets and dialogs, read on screen from every sheet of the English
/// originals (swiftui editor; swiftdata new and edit book, delete confirmation, summary), plus a few
/// plain controls of the same kind. A file panel needs others (a browser, outline, table, list, split
/// view, sidebar, path control) or lives in another process (a remote view).
let sheetRoles: Set<String> = ["AXGroup", "AXScrollArea", "AXScrollBar", "AXHeading", "AXStaticText", "AXTextField",
    "AXTextArea", "AXPopUpButton", "AXMenuButton", "AXDateTimeArea", "AXIncrementor", "AXButton", "AXCheckBox",
    "AXRadioButton", "AXRadioGroup", "AXSlider", "AXValueIndicator", "AXImage", "AXProgressIndicator",
    "AXDisclosureTriangle", "AXLink", "AXComboBox", "AXColorWell", "AXLevelIndicator"]

/// nil when the sheet is positively one of the app's own (decision D-0095); otherwise why it is, or
/// may be, a file panel. Every element of its subtree must be readable, belong to the app's process,
/// carry an allowed role and no identifier naming a panel; a subtree of more than 4000 elements, an
/// element without a role, or an empty subtree is "cannot tell", which refuses too.
func filePanelSignal(_ root: AXUIElement) -> String? {
    var stack = children(root), seen = 0
    if stack.isEmpty { return "the sheet's contents cannot be read" }
    while let e = stack.popLast() {
        seen += 1
        if seen > 4000 { return "its accessibility tree is too large to read completely" }
        var owner: pid_t = 0
        guard AXUIElementGetPid(e, &owner) == .success, owner == pid else {
            return "an element of it belongs to another process (a remote view?)"
        }
        guard let role = attribute(e, kAXRoleAttribute) as? String else { return "an element of it has no role" }
        guard sheetRoles.contains(role) else { return "it holds an element of role \(role), which the app's own sheets do not use" }
        let ident = (attribute(e, kAXIdentifierAttribute) as? String ?? "").lowercased()
        if ["savepanel", "openpanel", "filebrowser", "browser", "sidebar", "pathcontrol"].contains(where: { ident.contains($0) }) {
            return "an element is identified as \(ident)"
        }
        stack.append(contentsOf: children(e))
    }
    return nil
}

/// The checked window (and, on a `sheet` row, its one sheet), or a refusal (see "Safety" above).
func checkedWindow() -> Checked {
    let app = AXUIElementCreateApplication(pid)
    let axWindows = (attribute(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard !axWindows.isEmpty else { refuse("the app (pid \(pid)) has no window the Accessibility API can see") }
    var standard: [CGRect] = []
    var sheets: [(frame: CGRect, parent: CGRect)] = []
    for w in axWindows {
        let sub = attribute(w, kAXSubroleAttribute) as? String ?? "none"
        guard sub == (kAXStandardWindowSubrole as String) else {
            refuse("the app shows a window that is not a standard window (subrole \(sub): a dialog or a file panel?)")
        }
        guard let f = frame(w) else { refuse("a window of the app has no frame") }
        standard.append(f)
        for c in children(w) where (attribute(c, kAXRoleAttribute) as? String) == (kAXSheetRole as String) {
            guard allowSheet else { refuse("the app shows a sheet, and this row of screens.tsv is not marked `sheet`") }
            if let why = filePanelSignal(c) { refuse("the sheet is or may be a file panel: \(why)") }
            guard let sf = frame(c) else { refuse("the sheet has no frame") }
            sheets.append((sf, f))
        }
    }
    guard sheets.count <= 1 else { refuse("the app shows \(sheets.count) sheets; one is allowed on a `sheet` row") }
    // A sheet hangs from its window and may reach below it (seen on screen: a 625 pt editor sheet on
    // a 572 pt window); it must at least overlap the window it belongs to.
    if let s = sheets.first, !s.parent.intersects(s.frame) {
        refuse("the sheet \(s.frame) does not touch its window \(s.parent)")
    }
    let mine = onScreenWindows().filter { $0.pid == pid && $0.layer == 0 && $0.bounds.width >= 50 && $0.bounds.height >= 50 }
    guard !mine.isEmpty else { refuse("the app (pid \(pid)) has no on-screen window") }
    var sheetWin: CGWin? = nil
    for w in mine where !standard.contains(where: { near($0, w.bounds) }) {
        if let s = sheets.first, near(s.frame, w.bounds), sheetWin == nil {
            sheetWin = w
        } else {
            refuse("the app owns an on-screen window (id \(w.id)) that is not one of its standard windows or its sheet")
        }
    }
    let main = mine.filter { w in standard.contains(where: { near($0, w.bounds) }) }
    guard let best = main.max(by: { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height }) else {
        refuse("no on-screen window matches a standard window of the app")
    }
    if let s = sheets.first {
        guard near(s.parent, best.bounds) else { refuse("the sheet belongs to another window than the one captured") }
    }
    return Checked(window: best, sheet: sheetWin)
}

/// The app is frontmost, and the frontmost layer-0 window on screen is the app's.
func requireFrontmost(activating: Bool) {
    if activating {
        NSRunningApplication(processIdentifier: pid)?.activate()
    }
    let deadline = Date().addingTimeInterval(activating ? 2 : 0.2)
    repeat {
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let topWindow = onScreenWindows().first(where: { $0.layer == 0 && $0.alpha > 0 })
        if front == pid && topWindow?.pid == pid { return }
    } while Date() < deadline
    refuse("the app under test (pid \(pid)) is not the frontmost application with the frontmost window")
}

/// A point inside the checked window whose topmost on-screen window is the app's.
func requirePoint(_ at: CGPoint, in win: CGWin) {
    guard win.bounds.insetBy(dx: 1, dy: 1).contains(at) else { refuse("the point \(at) is outside the app's window \(win.bounds)") }
    // What would receive a click there, as the Accessibility API hit-tests it. (Seen on screen: the
    // topmost CG window at every point is the Dock's full-screen, click-through layer-20 window, so
    // the CG window order cannot tell who gets the click; the AX hit test can.)
    var hit: AXUIElement?
    let err = AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(at.x), Float(at.y), &hit)
    var owner: pid_t = 0
    guard err == .success, let h = hit, AXUIElementGetPid(h, &owner) == .success else {
        refuse("cannot tell which app is under the point \(at)")
    }
    guard owner == pid else { refuse("the element under the point \(at) belongs to another process (pid \(owner))") }
}

func post(_ type: CGEventType, _ at: CGPoint, _ win: CGWin, _ button: CGMouseButton = .left) {
    requireFrontmost(activating: false)
    requirePoint(at, in: win)
    CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: at, mouseButton: button)?.post(tap: .cghidEventTap)
    usleep(20_000)
}

func click(_ at: CGPoint, _ win: CGWin, right: Bool = false) {
    if right {
        post(.rightMouseDown, at, win, .right); post(.rightMouseUp, at, win, .right)
    } else {
        post(.leftMouseDown, at, win); post(.leftMouseUp, at, win)
    }
}

func key(_ code: CGKeyCode, _ flags: CGEventFlags, unicode: UInt16? = nil) {
    for down in [true, false] {
        requireFrontmost(activating: false)
        let ev = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)
        ev?.flags = flags
        if var c = unicode { ev?.keyboardSetUnicodeString(stringLength: 1, unicodeString: &c) }
        ev?.postToPid(pid)
        usleep(20_000)
    }
}

func windowPoint(_ s: String, _ win: CGWin) -> CGPoint {
    let parts = s.split(separator: ",").compactMap { Double($0) }
    guard parts.count == 2 else { die("a point is written x,y relative to the window: \(s)") }
    return CGPoint(x: win.bounds.minX + parts[0], y: win.bounds.minY + parts[1])
}

/// Depth-first search of the app's accessibility tree, at most 20000 elements.
func find(_ roles: Set<String>, _ match: (AXUIElement) -> Bool) -> AXUIElement? {
    var stack = [AXUIElementCreateApplication(pid)]
    var seen = 0
    while let e = stack.popLast(), seen < 20000 {
        seen += 1
        if let role = attribute(e, kAXRoleAttribute) as? String, roles.contains(role), match(e) { return e }
        stack.append(contentsOf: children(e).reversed())
    }
    return nil
}

let rowRoles: Set<String> = ["AXRow", "AXCell", "AXOutlineRow", "AXStaticText", "AXGroup", "AXHeading"]
let buttonRoles: Set<String> = ["AXButton", "AXCheckBox", "AXRadioButton", "AXMenuItem", "AXMenuButton",
                                "AXPopUpButton", "AXTab", "AXToolbarButton", "AXLink"]

switch command {
case "window":
    print(checkedWindow().window.id)
case "window-ids":
    let c = checkedWindow()
    print("\(c.window.id)" + (c.sheet.map { " \($0.id)" } ?? ""))
case "has-window":
    guard args.count == 4 else { die("usage: ui has-window <pid> <text>") }
    _ = checkedWindow()
    let app = AXUIElementCreateApplication(pid)
    let titles = ((attribute(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []).compactMap { attribute($0, kAXTitleAttribute) as? String }
    guard titles.contains(where: { $0.contains(args[3]) }) else { die("no standard window's title contains '\(args[3])' (titles: \(titles))") }
    print(titles.first(where: { $0.contains(args[3]) })!)
case "shot":
    guard args.count == 4 else { die("usage: ui shot <pid> <png>") }
    let checked = checkedWindow()
    let w = checked.window
    try? FileManager.default.removeItem(atPath: args[3])
    func capture(_ id: Int, _ path: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        p.arguments = ["-x", "-o", "-l", String(id), path]
        do { try p.run() } catch { die("screencapture could not be started") }
        p.waitUntilExit()
        guard p.terminationStatus == 0, FileManager.default.fileExists(atPath: path) else {
            die("screencapture failed (Screen Recording permission? a locked screen?)")
        }
    }
    capture(w.id, args[3])
    if let sheet = checked.sheet {
        // Seen on screen (macOS 27): `screencapture -l <window>` captures the window together with
        // its attached sheet (the window group) and nothing else; the image covers the union of the
        // two frames. Checked here, so that a sheet left out of the image is noticed.
        guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[3]) as CFURL, nil),
              let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { die("cannot read the captured image") }
        let u = w.bounds.union(sheet.bounds)
        let sx = CGFloat(img.width) / u.width, sy = CGFloat(img.height) / u.height
        guard abs(sx - sy) < 0.02, sx >= 0.98 else {
            try? FileManager.default.removeItem(atPath: args[3])
            die("the image (\(img.width)x\(img.height)) is not the window with its sheet (\(u.size)); deleted")
        }
    }
    // The state may have changed while capturing (a panel opened): check again, else no PNG.
    let again = checkedWindowOrNil()
    if again?.window.id != w.id || again?.sheet?.id != checked.sheet?.id {
        try? FileManager.default.removeItem(atPath: args[3])
        refuse("the app's windows changed while the screenshot was taken; the PNG was deleted")
    }
case "dump":
    // Roles, subroles and identifiers of the app's accessibility tree, with depth: no titles, no
    // values (they may name the user's files). For confirming the file-panel signature (R1).
    var stack: [(AXUIElement, Int)] = [(AXUIElementCreateApplication(pid), 0)]
    var n = 0
    while let (e, d) = stack.popLast(), n < 3000 {
        n += 1
        let role = attribute(e, kAXRoleAttribute) as? String ?? "-"
        let sub = attribute(e, kAXSubroleAttribute) as? String ?? "-"
        let ident = attribute(e, kAXIdentifierAttribute) as? String ?? "-"
        print(String(repeating: " ", count: d) + "\(role) \(sub) \(ident)")
        stack.append(contentsOf: children(e).reversed().map { ($0, d + 1) })
    }
    do {
        let app = AXUIElementCreateApplication(pid)
        for w in (attribute(app, kAXWindowsAttribute) as? [AXUIElement]) ?? [] {
            for c in children(w) where (attribute(c, kAXRoleAttribute) as? String) == (kAXSheetRole as String) {
                print("sheet: file-panel signal: \(filePanelSignal(c) ?? "none")")
            }
            if (attribute(w, kAXSubroleAttribute) as? String) != (kAXStandardWindowSubrole as String) {
                print("non-standard window: file-panel signal: \(filePanelSignal(w) ?? "none")")
            }
        }
    }
case "click-row", "right-click-row":
    guard args.count == 4 else { die("usage: ui \(command) <pid> <text>") }
    requireFrontmost(activating: true)
    let win = checkedWindow().window
    guard let e = find(rowRoles, { texts($0).contains { $0.contains(nfc(args[3])) } }) else { die("no row or text containing '\(args[3])'") }
    // A mouse click at the element's centre, as a person selects a row (seen on screen: AXPress on
    // a list row's text reports success and selects nothing). The frontmost and point checks apply.
    guard let f = frame(e) else { die("the element '\(args[3])' has no position") }
    click(CGPoint(x: f.midX, y: f.midY), win, right: command == "right-click-row")
case "click-button":
    guard args.count == 4 else { die("usage: ui click-button <pid> <title>") }
    requireFrontmost(activating: true)
    _ = checkedWindow()
    guard let e = find(buttonRoles, { texts($0).contains(nfc(args[3])) }) else { die("no button titled '\(args[3])'") }
    guard AXUIElementPerformAction(e, kAXPressAction as CFString) == .success else { die("the button '\(args[3])' could not be pressed") }
case "key":
    guard args.count == 4 else { die("usage: ui key <pid> <combo>") }
    let codes: [String: CGKeyCode] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12,
        "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23,
        "9": 25, "7": 26, "8": 28, "0": 29, "o": 31, "u": 32, "i": 34, "p": 35, "l": 37, "j": 38, "k": 40,
        "n": 45, "m": 46, "return": 36, "tab": 48, "space": 49, "delete": 51, "escape": 53,
        "left": 123, "right": 124, "down": 125, "up": 126, ",": 43, ".": 47, "/": 44,
    ]
    var flags: CGEventFlags = []
    var code: CGKeyCode? = nil
    for part in args[3].lowercased().split(separator: "+").map(String.init) {
        switch part {
        case "cmd": flags.insert(.maskCommand)
        case "shift": flags.insert(.maskShift)
        case "alt", "option": flags.insert(.maskAlternate)
        case "ctrl", "control": flags.insert(.maskControl)
        default: code = codes[part]
        }
    }
    guard let c = code else { die("unknown key in '\(args[3])'") }
    requireFrontmost(activating: true)
    _ = checkedWindow()
    key(c, flags)
case "type":
    guard args.count == 4 else { die("usage: ui type <pid> <text>") }
    requireFrontmost(activating: true)
    _ = checkedWindow()
    for ch in args[3].utf16 {
        key(0, [], unicode: ch)
    }
case "drag":
    guard args.count == 5 else { die("usage: ui drag <pid> <x1>,<y1> <x2>,<y2>") }
    requireFrontmost(activating: true)
    let win = checkedWindow().window
    let from = windowPoint(args[3], win), to = windowPoint(args[4], win)
    let points = (0...20).map { i -> CGPoint in
        let t = Double(i) / 20
        return CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t)
    }
    for p in points { requirePoint(p, in: win) }   // every point first, before any event
    post(.leftMouseDown, from, win)
    for p in points.dropFirst() { post(.leftMouseDragged, p, win) }
    post(.leftMouseUp, to, win)
case "long-press":
    guard args.count == 5, let seconds = Double(args[4]) else { die("usage: ui long-press <pid> <x>,<y> <seconds>") }
    requireFrontmost(activating: true)
    let win = checkedWindow().window
    let at = windowPoint(args[3], win)
    post(.leftMouseDown, at, win)
    usleep(useconds_t(seconds * 1_000_000))
    post(.leftMouseUp, at, win)
case "click-at":
    guard args.count == 4 else { die("usage: ui click-at <pid> <x>,<y>") }
    requireFrontmost(activating: true)
    let win = checkedWindow().window
    click(windowPoint(args[3], win), win)
case "hover":
    guard args.count == 4 else { die("usage: ui hover <pid> <x>,<y>") }
    requireFrontmost(activating: true)
    let win = checkedWindow().window
    let to = windowPoint(args[3], win)
    // A short approach (the last 10 points of the way in 5 steps), then a moment to settle.
    let from = CGPoint(x: to.x - 10, y: to.y - 10)
    let steps = (0...5).map { i -> CGPoint in
        let t = Double(i) / 5
        return CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t)
    }
    for p in steps { requirePoint(p, in: win) }   // every point first, before any event
    for p in steps { post(.mouseMoved, p, win) }
    usleep(500_000)
default:
    die("unknown command '\(command)'")
}

/// checkedWindow() without refusing: nil when it would refuse (run in a child process, since a
/// refusal exits).
func checkedWindowOrNil() -> Checked? {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
    p.arguments = (allowSheet ? ["--sheet"] : []) + ["window-ids", String(pid)]
    let pipe = Pipe()
    p.standardOutput = pipe
    do { try p.run() } catch { return nil }
    p.waitUntilExit()
    guard p.terminationStatus == 0 else { return nil }
    let out = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).split(separator: " ").map(String.init)
    guard let wid = out.first.flatMap({ Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }) else { return nil }
    let sid = out.count > 1 ? Int(out[1].trimmingCharacters(in: .whitespacesAndNewlines)) : nil
    let all = onScreenWindows()
    guard let w = all.first(where: { $0.id == wid }) else { return nil }
    return Checked(window: w, sheet: sid.flatMap { id in all.first(where: { $0.id == id }) })
}
