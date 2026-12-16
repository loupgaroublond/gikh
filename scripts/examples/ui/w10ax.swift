// name: the W10 Accessibility reader: the viewer's panes (text areas, with frames) and the texts of its own window
// The W10 GUI checks' reader (docs/w10-test-plan.md §2.2 W10.4, W10.5). Compiled with swiftc into the check's
// temporary directory, like ui/ui.swift; it sends no event and takes no screenshot: it only reads the app's own
// standard windows through the Accessibility API (the permission ui.swift needs too).
//
//   w10ax panes <pid>   one line per text area of the app's window: `pane <x> <y> <width> <height>` (screen points)
//   w10ax texts <pid>   one line per static text, outline row cell or button of the app's window: `text <value>`
//
// Safety, as ui.swift's (when in doubt it reads nothing, prints a line starting "NOT RUN:" and exits 2): the app must
// have exactly one Accessibility window, a standard window (subrole AXStandardWindow) with no sheet. A dialog, a panel
// or a sheet (a system file panel above all, QUESTIONS.md I6, I7) is never read: the check stops before reading it.
import ApplicationServices
import Foundation

func notRun(_ why: String) -> Never {
    print("NOT RUN: \(why)")
    exit(2)
}
func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var value: AnyObject?
    return AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success ? value : nil
}
func string(_ element: AXUIElement, _ name: String) -> String? { attribute(element, name) as? String }
func children(_ element: AXUIElement) -> [AXUIElement] { attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? [] }
func frame(_ element: AXUIElement) -> CGRect? {
    guard let p = attribute(element, kAXPositionAttribute), let s = attribute(element, kAXSizeAttribute),
          CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
    var point = CGPoint.zero
    var size = CGSize.zero
    guard AXValueGetValue(p as! AXValue, .cgPoint, &point), AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
    return CGRect(origin: point, size: size)
}

let arguments = CommandLine.arguments
guard arguments.count == 3, ["panes", "texts"].contains(arguments[1]), let pid = pid_t(arguments[2]) else {
    print("usage: w10ax panes|texts <pid>")
    exit(64)
}
guard AXIsProcessTrusted() else { notRun("the Accessibility permission is missing for the process running this check") }
let app = AXUIElementCreateApplication(pid)
let windows = attribute(app, kAXWindowsAttribute) as? [AXUIElement] ?? []
guard windows.count == 1 else { notRun("the app shows \(windows.count) windows, not exactly one") }
let window = windows[0]
guard string(window, kAXSubroleAttribute) == kAXStandardWindowSubrole else { notRun("the app's window is not a standard window") }
guard !children(window).contains(where: { string($0, kAXRoleAttribute) == kAXSheetRole }) else { notRun("the app's window carries a sheet") }

var lines: [String] = []
var seen = 0
@MainActor func walk(_ element: AXUIElement, depth: Int) {
    seen += 1
    guard depth < 40, seen < 20_000 else { return }
    let role = string(element, kAXRoleAttribute) ?? ""
    if role == kAXSheetRole { notRun("a sheet appeared while reading") }
    if arguments[1] == "panes", role == kAXTextAreaRole, let f = frame(element) {
        lines.append(String(format: "pane %.0f %.0f %.0f %.0f", f.minX, f.minY, f.width, f.height))
    }
    if arguments[1] == "texts", [kAXStaticTextRole, kAXButtonRole, kAXCellRole, kAXRowRole, "AXHeading"].contains(role) {
        for name in [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute] {
            if let text = string(element, name), !text.isEmpty, role != kAXTextAreaRole {
                lines.append("text \(text.replacingOccurrences(of: "\n", with: " "))")
                break
            }
        }
    }
    if role == kAXTextAreaRole { return }   // never the document's text itself
    for child in children(element) { walk(child, depth: depth + 1) }
}
walk(window, depth: 0)
print(lines.joined(separator: "\n"))
