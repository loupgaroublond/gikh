// name: W10 model probe: the code viewer's logic, tested without a screen (W10.1–W10.5)
// Locked test of W10 (docs/w10-test-plan.md §2.2). Written before the W10 implementation, by the tests author.
//
// How it is built (scripts/examples/check-w10.sh, w10_probe): `gikh compile` of every Examples/viewer/Sources/*.gikh
// except the one holding `@main` (its Mode C has a line `@main`), with this file passed to swiftc after `--`. So the
// code under test is the committed Yiddish app, put through B→C exactly as the build does; only this probe is plain
// Swift. It is written in Mode C: framework names in English, the app's own names as Mode C spells them (the Yiddish
// names of the .gikh files). Why not Mode A converted by `gikh to-yiddish`, like the highlighter driver next door:
// this probe reads AppKit state the app never reads (NSLayoutManager, attributes of an NSAttributedString), and
// ביבליאָטעק wraps only what the apps use (design: "covers exactly what the five example apps need").
// If the app renames one of the names below, this file no longer compiles, and the check says so: a rename of the
// app's API is a change of this locked test (DECISIONS.md entry, review), never an edit to make it pass.
//
// Usage: probe <section> <arguments>; every line it prints starts with PASS, FAIL or INFO; exit 1 on any FAIL.
//   probe document                               W10.1  the document type the app declares and reads
//   probe layout   <file.gikh> <Keywords.txt>    W10.2  every line right-aligned, indentation from the right,
//                                                       markers invisible (TextKit layout, no window)
//   probe colours  <file.gikh> <Keywords.txt>    W10.3  distinct colours per class, applied to every token
//   probe tree     <scratch dir> <sample root>   W10.4  the file-tree model on a made tree and on the sample
//   probe workspace <sample root>                W10.4  selecting a file opens it; W10.5 panes side by side
import AppKit
import UniformTypeIdentifiers

nonisolated(unsafe) var failures = 0  // one thread: the probe runs top to bottom
func check(_ ok: Bool, _ what: String) {
    print(ok ? "PASS: \(what)" : "FAIL: \(what)")
    if !ok { failures += 1 }
}
func info(_ what: String) { print("INFO: \(what)") }
func finish() -> Never {
    print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
    exit(failures == 0 ? 0 : 1)
}
func scalars(_ text: String) -> [UInt32] { text.unicodeScalars.map(\.value) }
func readText(_ path: String) -> String {
    guard let text = try? String(contentsOfFile: path, encoding: .utf8) else {
        print("FAIL: cannot read \(path)")
        exit(1)
    }
    return text
}
func highlighter(keywordsAt path: String) -> ״סינטאַקס־אױסהײבער {
    let words = ״שליסלװאָרט־ליסטע.װערטער(אין: readText(path))
    check(words.count >= 50, "Keywords.txt yields \(words.count) keyword words (at least 50)")
    return ״סינטאַקס־אױסהײבער(שליסלװערטער: words)
}
let markers: Set<UInt32> = [0x200F, 0x2066, 0x2067, 0x2068, 0x2069]

let arguments = CommandLine.arguments
guard arguments.count >= 2 else {
    print("FAIL: usage: probe document | layout <file> <keywords> | colours <file> <keywords> | tree <scratch> <samples> | workspace <samples>")
    exit(2)
}

switch arguments[1] {

// MARK: W10.1
case "document":
    let type = UTType.ייִדיש־מקור
    check(type.identifier == "org.gikh.source", "the app's source type is org.gikh.source (\(type.identifier))")
    check(type.conforms(to: .sourceCode), "org.gikh.source conforms to public.source-code")
    check(״מקור־דאָקומענט.readableContentTypes == [type], "the document reads exactly org.gikh.source")
    let sample = "\u{200F}\u{2067}א = ⁨\"ב\"⁩\u{2069}\n\u{200F}    \u{2067}}\u{2069}\n"
    check(scalars(״מקור־דאָקומענט(טעקסט: sample).טעקסט) == scalars(sample),
          "a document keeps its text scalar for scalar, markers included")
    finish()

// MARK: W10.2
case "layout":
    guard arguments.count == 4 else { print("FAIL: usage: probe layout <file.gikh> <Keywords.txt>"); exit(2) }
    let text = readText(arguments[2])
    let styled = ״מקור־סטיל.אַטריבוטירט־טעקסט(פֿאַר: text, אױסהײבער: highlighter(keywordsAt: arguments[3]))
    check(styled.string == text, "the styled text is the document's text, unchanged")
    var everyParagraph = styled.length > 0
    var clearMarkers = true
    let ns = text as NSString
    for offset in 0..<styled.length {
        let paragraph = styled.attribute(.paragraphStyle, at: offset, effectiveRange: nil) as? NSParagraphStyle
        if paragraph?.baseWritingDirection != .rightToLeft || paragraph?.alignment != .right { everyParagraph = false }
        if markers.contains(UInt32(ns.character(at: offset))) {
            let colour = styled.attribute(.foregroundColor, at: offset, effectiveRange: nil) as? NSColor
            if colour?.alphaComponent ?? 1 > 0 { clearMarkers = false }
        }
    }
    check(everyParagraph, "every paragraph is right to left and right-aligned")
    check(clearMarkers, "every marker is drawn in a transparent colour")

    // Lay the text out with TextKit, as the text view does, in a container 700 points wide.
    func measure(_ attributed: NSAttributedString) -> (lines: [(line: Int, indent: Int, right: CGFloat)], markerWidth: CGFloat, space: CGFloat) {
        let width: CGFloat = 700
        let storage = NSTextStorage(attributedString: attributed)
        let layout = NSLayoutManager()
        let container = NSTextContainer(size: NSSize(width: width, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        layout.ensureLayout(for: container)
        let font = attributed.attribute(.font, at: 0, effectiveRange: nil) as? NSFont ?? NSFont.monospacedSystemFont(ofSize: 14, weight: .regular)
        let space = (" " as NSString).size(withAttributes: [.font: font]).width
        var result: [(line: Int, indent: Int, right: CGFloat)] = []
        var markerWidth: CGFloat = 0
        var start = 0
        var number = 0
        while start < ns.length {
            let lineRange = ns.lineRange(for: NSRange(location: start, length: 0))
            number += 1
            var index = lineRange.location
            var indent = 0
            while index < NSMaxRange(lineRange) {
                let unit = UInt32(ns.character(at: index))
                if markers.contains(unit) {
                    let glyphs = layout.glyphRange(forCharacterRange: NSRange(location: index, length: 1), actualCharacterRange: nil)
                    if glyphs.length > 0 {
                        markerWidth = max(markerWidth, layout.boundingRect(forGlyphRange: glyphs, in: container).width)
                    }
                    index += 1
                } else if unit == 0x20 {
                    indent += 1
                    index += 1
                } else {
                    break
                }
            }
            if index < NSMaxRange(lineRange), ns.character(at: index) != 0x0A {
                let glyphs = layout.glyphRange(forCharacterRange: NSRange(location: index, length: 1), actualCharacterRange: nil)
                result.append((number, indent, layout.boundingRect(forGlyphRange: glyphs, in: container).maxX - width))
            }
            start = NSMaxRange(lineRange)
        }
        return (result, markerWidth, space)
    }
    let measured = measure(styled)
    let levels = Set(measured.lines.map(\.indent))
    check(measured.lines.count >= 10 && levels.count >= 3,
          "the file has \(measured.lines.count) non-blank lines at \(levels.count) indentation levels (at least 10 and 3)")
    // The first character after the indentation stands at the right edge minus one space per indentation column.
    let tolerance: CGFloat = 1.5
    var misplaced: [String] = []
    for line in measured.lines where abs(line.right + CGFloat(line.indent) * measured.space) > tolerance {
        misplaced.append("line \(line.line): indentation \(line.indent), first character ends \(String(format: "%.1f", -line.right)) points from the right edge")
    }
    check(misplaced.isEmpty, "every line's first character ends at the right edge minus its indentation (\(measured.lines.count) lines, ±\(tolerance) points)"
          + (misplaced.isEmpty ? "" : "; first: \(misplaced[0])"))
    check(measured.markerWidth <= 0.01, "no marker takes any width (widest: \(String(format: "%.3f", measured.markerWidth)) points)")
    // Negative control: the same text laid out left to right must fail the measurement, or it proves nothing.
    let leftToRight = NSMutableAttributedString(attributedString: styled)
    let plain = NSMutableParagraphStyle()
    plain.baseWritingDirection = .leftToRight
    plain.alignment = .left
    leftToRight.addAttribute(.paragraphStyle, value: plain, range: NSRange(location: 0, length: leftToRight.length))
    let control = measure(leftToRight)
    check(control.lines.contains { abs($0.right + CGFloat($0.indent) * control.space) > tolerance },
          "negative control: the same text laid out left to right fails the measurement")
    finish()

// MARK: W10.3
case "colours":
    guard arguments.count == 4 else { print("FAIL: usage: probe colours <file.gikh> <Keywords.txt>"); exit(2) }
    let text = readText(arguments[2])
    let marker = highlighter(keywordsAt: arguments[3])
    func colour(_ kind: ״טאָקען־סאָרט) -> NSColor { ״מקור־סטיל.קאָליר(פֿאַר: kind) }
    let named: [(String, ״טאָקען־סאָרט)] = [("keyword", .שליסלװאָרט), ("type name", .טיפּ־נאָמען), ("name", .נאָמען),
                                          ("string", .שטריקל), ("comment", .באַמערקונג)]
    for (i, a) in named.enumerated() {
        check(colour(a.1) != NSColor.labelColor && colour(a.1) != NSColor.clear, "\(a.0)s have a colour of their own, not the text colour")
        for b in named[(i + 1)...] where !(a.0.hasSuffix("name") && b.0.hasSuffix("name")) {
            check(colour(a.1) != colour(b.1), "\(a.0)s and \(b.0)s have different colours")
        }
    }
    check(colour(.מאַרקער) == NSColor.clear, "markers are transparent")
    // Every token of the file carries its class's colour, on every UTF-16 unit.
    let styled = ״מקור־סטיל.אַטריבוטירט־טעקסט(פֿאַר: text, אױסהײבער: marker)
    let tokens = marker.טאָקענס(אין: text)
    var counts: [String: Int] = [:]
    var wrong: [String] = []
    for token in tokens {
        let range = NSRange(token.אינטערװאַל, in: text)
        for offset in range.location..<NSMaxRange(range) {
            let shown = styled.attribute(.foregroundColor, at: offset, effectiveRange: nil) as? NSColor
            if shown != colour(token.סאָרט) { wrong.append("UTF-16 offset \(offset)"); break }
        }
        for (name, kind) in named where kind == token.סאָרט { counts[name, default: 0] += 1 }
    }
    check(wrong.isEmpty, "every one of the \(tokens.count) tokens is drawn in its class's colour" + (wrong.isEmpty ? "" : "; first wrong at \(wrong[0])"))
    for name in ["keyword", "name", "string", "comment"] {
        check((counts[name] ?? 0) + (name == "name" ? counts["type name"] ?? 0 : 0) > 0, "the file shows at least one \(name)")
    }
    // The resolved colours, for the screenshot's pixel test (scripts/examples/w10_pixels.py): sRGB 0–255.
    for appearanceName in [NSAppearance.Name.aqua, .darkAqua] {
        guard let appearance = NSAppearance(named: appearanceName) else { continue }
        appearance.performAsCurrentDrawingAppearance {
            for (name, kind) in named {
                if let c = colour(kind).usingColorSpace(.sRGB) {
                    print("INFO: rgb \(appearanceName == .aqua ? "light" : "dark") \(name.replacingOccurrences(of: " ", with: "-")) "
                          + "\(Int((c.redComponent * 255).rounded())) \(Int((c.greenComponent * 255).rounded())) \(Int((c.blueComponent * 255).rounded()))")
                }
            }
        }
    }
    finish()

// MARK: W10.4
case "tree":
    guard arguments.count == 4 else { print("FAIL: usage: probe tree <scratch dir> <sample root>"); exit(2) }
    let fm = FileManager.default
    let root = URL(fileURLWithPath: arguments[2]).appendingPathComponent("tree", isDirectory: true)
    try? fm.removeItem(at: root)
    func make(_ path: String) {
        let url = root.appendingPathComponent(path)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !path.hasSuffix("/") { fm.createFile(atPath: url.path, contents: Data("\u{200F}\u{2067}א\u{2069}\n".utf8)) }
    }
    // Made tree: names chosen so that order, filtering and depth are each tested once.
    for path in ["ב.gikh", "א.gikh", "10.gikh", "9.gikh", "נאָטיץ.txt", ".פֿאַרבאָרגן.gikh",
                 ".פֿאַרבאָרגן/ג.gikh", "לײדיק/", "נאָר־טעקסט/א.txt",
                 "ז/ב.gikh", "ז/א/ג.gikh", "ה/ד.gikh",
                 "1/2/3/4/5/6/7/8/טיף.gikh", "1/2/3/4/5/6/7/נאָענט.gikh"] {
        make(path)
    }
    func describe(_ nodes: [״טעקע־קנופּ]) -> String {
        nodes.map { $0.איז־פּאַפּקע ? "\($0.נאָמען)[\(describe($0.קינדער ?? []))]" : $0.נאָמען }.joined(separator: " ")
    }
    let made = describe(״טעקע־בױם.קנופּן(אין: root))
    // Folders first, then files, each in Finder order (9 before 10); hidden items, non-.gikh files and folders
    // with no .gikh file are left out; the sidebar looks 8 levels deep: 1/…/7/נאָענט.gikh is level 7, 1/…/8/טיף.gikh
    // is level 8 and not shown.
    let expected = "1[2[3[4[5[6[7[נאָענט.gikh]]]]]]] ה[ד.gikh] ז[א[ג.gikh] ב.gikh] 9.gikh 10.gikh א.gikh ב.gikh"
    check(made == expected, "the made tree reads as: \(expected)" + (made == expected ? "" : " (got: \(made))"))
    let fileNode = ״טעקע־בױם.קנופּן(אין: root).first { $0.נאָמען == "א.gikh" }
    check(fileNode?.קינדער == nil && fileNode?.איז־פּאַפּקע == false, "a file has no children, so the list shows no disclosure triangle for it")
    check(״טעקע־בױם.קנופּן(אין: root.appendingPathComponent("לײדיק")).isEmpty, "an empty folder gives no rows")
    // The sample project: what the sidebar shows equals what is on disk (folders holding .gikh files, .gikh files).
    let sample = URL(fileURLWithPath: arguments[3])
    func onDisk(_ folder: URL) -> String {
        let names = ((try? fm.contentsOfDirectory(atPath: folder.path)) ?? []).filter { !$0.hasPrefix(".") }
        var folders: [String] = []
        var files: [String] = []
        for name in names {
            var isFolder: ObjCBool = false
            fm.fileExists(atPath: folder.appendingPathComponent(name).path, isDirectory: &isFolder)
            if isFolder.boolValue {
                let inner = onDisk(folder.appendingPathComponent(name))
                if !inner.isEmpty { folders.append("\(name)[\(inner)]") }
            } else if name.hasSuffix(".gikh") {
                files.append(name)
            }
        }
        let order = { (a: String, b: String) in a.localizedStandardCompare(b) == .orderedAscending }
        return (folders.sorted(by: order) + files.sorted(by: order)).joined(separator: " ")
    }
    let shown = describe(״טעקע־בױם.קנופּן(אין: sample))
    info("the sample's sidebar: \(shown)")
    check(shown == onDisk(sample) && shown.contains("[") && shown.split(separator: " ").count >= 3,
          "the sample project's sidebar shows its folders and .gikh files as they are on disk, folders first")
    finish()

// MARK: W10.4 and W10.5
case "workspace":
    guard arguments.count == 3 else { print("FAIL: usage: probe workspace <sample root>"); exit(2) }
    let sample = URL(fileURLWithPath: arguments[2])
    let model = sample.appendingPathComponent("מאָדעל", isDirectory: true)
    let fm = FileManager.default
    let gikhFiles = ((try? fm.contentsOfDirectory(atPath: model.path)) ?? []).filter { $0.hasSuffix(".gikh") && !$0.hasPrefix(".") }
        .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    guard gikhFiles.count >= 2 else { print("FAIL: the sample folder מאָדעל holds fewer than two .gikh files"); exit(1) }
    let first = model.appendingPathComponent(gikhFiles[0])
    let second = model.appendingPathComponent(gikhFiles[1])
    let firstText = readText(first.path)
    let secondText = readText(second.path)
    func shows(_ pane: ״שױב?, _ url: URL, _ text: String) -> Bool {
        guard let pane, pane.טעקע־ור״ל?.standardizedFileURL == url.standardizedFileURL,
              pane.טיטל == url.lastPathComponent, case .טעקסט(let shown) = pane.אינהאַלט else { return false }
        return scalars(shown) == scalars(text)
    }
    // Opening a document: one pane, and its folder in the sidebar.
    let workspace = ״אַרבעטפּלאַץ(טעקסט: secondText, טעקע־ור״ל: second)
    check(workspace.שױבן.count == 1 && shows(workspace.פֿאָקוסירט־שױב, second, secondText), "the opened document is the one pane, focused, titled with its file name")
    check(workspace.װאָרצל־פּאַפּקע?.standardizedFileURL == model.standardizedFileURL, "the sidebar shows the document's folder")
    check(workspace.בױם.map(\.נאָמען) == gikhFiles, "the sidebar lists that folder's .gikh files in order: \(gikhFiles.joined(separator: " "))")
    // W10.4: selecting a file in the sidebar opens it in the focused pane.
    workspace.אױסגעקליבן־טעקע־ור״ל = first
    workspace.עפֿענען־אױסװאַל()
    check(workspace.שױבן.count == 1 && shows(workspace.פֿאָקוסירט־שױב, first, firstText), "selecting another file in the sidebar opens it in the focused pane")
    workspace.װײַזן־פּאַפּקע(sample)
    check(workspace.בױם.contains { $0.נאָמען == "מאָדעל" && $0.איז־פּאַפּקע }, "opening the project folder shows its subfolders in the sidebar")
    workspace.אױסגעקליבן־טעקע־ור״ל = model
    workspace.עפֿענען־אױסװאַל()
    check(shows(workspace.פֿאָקוסירט־שױב, first, firstText), "selecting a folder opens nothing")
    workspace.עפֿענען(sample.appendingPathComponent("ניטאָ.gikh"))
    if case .מפּלה = workspace.פֿאָקוסירט־שױב?.אינהאַלט { check(true, "a file that cannot be read shows a failure in its pane, not a crash") }
    else { check(false, "a file that cannot be read shows a failure in its pane, not a crash") }
    workspace.אױסגעקליבן־טעקע־ור״ל = first
    workspace.עפֿענען־אױסװאַל()
    check(shows(workspace.פֿאָקוסירט־שױב, first, firstText), "selecting the file again after a failure opens it")

    // W10.5: two or more files side by side in one window.
    workspace.צולײגן־שױב()
    check(workspace.שױבן.count == 2 && workspace.שױבן.last?.id == workspace.פֿאָקוסירט־שױב?.id, "adding a pane gives two panes, and the new one is focused")
    workspace.אױסגעקליבן־טעקע־ור״ל = second
    workspace.עפֿענען־אױסװאַל()
    check(shows(workspace.שױבן.first, first, firstText) && shows(workspace.שױבן.last, second, secondText),
          "with two panes, selecting a file opens it in the focused pane only: two different files tiled")
    workspace.צולײגן־שױב()
    workspace.צולײגן־שױב()
    check(workspace.שױבן.count == ״אַרבעטפּלאַץ.מערסט־שױבן && ״אַרבעטפּלאַץ.מערסט־שױבן >= 3, "panes can be added up to \(״אַרבעטפּלאַץ.מערסט־שױבן) (at least three)")
    check(!workspace.קען־צולײגן־שױב, "no pane can be added past the most")
    workspace.צולײגן־שױב()
    check(workspace.שױבן.count == ״אַרבעטפּלאַץ.מערסט־שױבן, "adding past the most does nothing")
    workspace.פֿאָקוס(workspace.שױבן[0].id)
    check(workspace.אױסגעקליבן־טעקע־ור״ל?.standardizedFileURL == first.standardizedFileURL, "focusing a pane selects its file in the sidebar")
    while workspace.שױבן.count > 1, let focused = workspace.פֿאָקוסירט־שױב {
        workspace.פֿאַרמאַכן־שױב(focused.id)
        if workspace.פֿאָקוסירט־שױב == nil { break }
    }
    check(workspace.שױבן.count == 1 && workspace.פֿאָקוסירט־שױב != nil, "closing panes leaves the last one, focused")
    if let last = workspace.פֿאָקוסירט־שױב { workspace.פֿאַרמאַכן־שױב(last.id) }
    check(workspace.שױבן.count == 1 && !workspace.קען־פֿאַרמאַכן־שױב, "the last pane cannot be closed")
    finish()

default:
    print("FAIL: unknown section \(arguments[1])")
    exit(2)
}
